import Flutter
import LocalAuthentication
import PDFKit
import Security
import UIKit
import UniformTypeIdentifiers
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private let worker = DispatchQueue(label: "ar.liberes.health.pdf")
  private let maxBytes = 12 * 1024 * 1024
  private var pendingPicker: FlutterResult?

  private var privacyCover: UIView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let center = NotificationCenter.default
    center.addObserver(self, selector: #selector(coverScene(_:)), name: UIScene.willDeactivateNotification, object: nil)
    center.addObserver(self, selector: #selector(uncoverScene(_:)), name: UIScene.didActivateNotification, object: nil)
    center.addObserver(self, selector: #selector(closePresentation(_:)), name: UIScene.didEnterBackgroundNotification, object: nil)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  @objc private func coverScene(_ note: Notification) {
    let scene = note.object as? UIWindowScene
    guard let window = scene?.windows.first(where: \.isKeyWindow), privacyCover == nil else { return }
    let cover = UIView(frame: window.bounds)
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.backgroundColor = UIColor(red: 0.15, green: 0.13, blue: 0.22, alpha: 1)
    window.addSubview(cover)
    privacyCover = cover
  }

  @objc private func uncoverScene(_ note: Notification) {
    privacyCover?.removeFromSuperview()
    privacyCover = nil
  }

  @objc private func closePresentation(_ note: Notification) {
    let callback = pendingPicker
    pendingPicker = nil
    callback?(nil)
    let scene = note.object as? UIWindowScene
    scene?.windows.first(where: \.isKeyWindow)?.rootViewController?.dismiss(animated: false)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "ar.liberes.health/vault",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "APP", message: nil, details: nil))
        return
      }
      switch call.method {
      case "unlock": self.authenticate(result)
      case "selectPdf": self.selectPdf(result)
      case "viewPdf":
        guard let bytes = call.arguments as? FlutterStandardTypedData else {
          result(self.failure("PDF"))
          return
        }
        self.viewPdf(bytes.data, result: result)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private func failure(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }

  private func authenticate(_ result: @escaping FlutterResult) {
    let context = LAContext()
    context.localizedCancelTitle = "Cancelar"
    guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
      result(failure("AUTH"))
      return
    }
    context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Desbloquear tu almacén de salud") {
      authenticated, _ in
      defer { context.invalidate() }
      guard authenticated else {
        DispatchQueue.main.async { result(self.failure("AUTH")) }
        return
      }
      do {
        let path = try self.databasePath()
        let key = try self.loadKey(context: context, at: path)
        try self.protectDatabase(at: path)
        DispatchQueue.main.async { result(["path": path.path, "key": key]) }
      } catch {
        DispatchQueue.main.async { result(self.failure("VAULT")) }
      }
    }
  }

  private func databasePath() throws -> URL {
    let manager = FileManager.default
    let support = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                  appropriateFor: nil, create: true)
    var directory = support.appendingPathComponent("LiberesVault", isDirectory: true)
    try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                attributes: [.protectionKey: FileProtectionType.complete])
    try manager.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: directory.path)
    var settings = URLResourceValues()
    settings.isExcludedFromBackup = true
    try directory.setResourceValues(settings)
    return directory.appendingPathComponent("personal.sqlite")
  }

  private func protectDatabase(at path: URL) throws {
    let manager = FileManager.default
    let attributes: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.complete]
    if manager.fileExists(atPath: path.path) {
      try manager.setAttributes(attributes, ofItemAtPath: path.path)
    } else if !manager.createFile(atPath: path.path, contents: nil, attributes: attributes) {
      throw VaultError.key
    }
  }

  private func loadKey(context: LAContext, at path: URL) throws -> String {
    let identity: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: "ar.liberes.health.vault",
      kSecAttrAccount as String: "database-v1",
    ]
    var query = identity
    query[kSecUseAuthenticationContext as String] = context
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var read: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &read)
    if status == errSecSuccess, let bytes = read as? Data, bytes.count == 32 {
      return bytes.map { String(format: "%02x", $0) }.joined()
    }
    guard status == errSecItemNotFound, !FileManager.default.fileExists(atPath: path.path),
          let access = SecAccessControlCreateWithFlags(
            nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .userPresence, nil
          ) else { throw VaultError.key }

    var bytes = [UInt8](repeating: 0, count: 32)
    let randomStatus = bytes.withUnsafeMutableBytes {
      SecRandomCopyBytes(kSecRandomDefault, $0.count, $0.baseAddress!)
    }
    guard randomStatus == errSecSuccess else { throw VaultError.key }
    var item = identity
    item[kSecAttrAccessControl as String] = access
    item[kSecValueData as String] = Data(bytes)
    guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw VaultError.key }
    return bytes.map { String(format: "%02x", $0) }.joined()
  }

  private var presenter: UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }
    var current = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
    while let next = current?.presentedViewController { current = next }
    return current
  }

  private func selectPdf(_ result: @escaping FlutterResult) {
    guard pendingPicker == nil, let presenter else {
      result(failure("PICKER"))
      return
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf], asCopy: false)
    picker.allowsMultipleSelection = false
    picker.delegate = self
    pendingPicker = result
    presenter.present(picker, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let callback = pendingPicker
    pendingPicker = nil
    callback?(nil)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let callback = pendingPicker else { return }
    pendingPicker = nil
    guard let url = urls.first else {
      callback(nil)
      return
    }
    worker.async {
      do {
        let bytes = try self.readPdf(url)
        let pages = try self.extractPages(bytes)
        DispatchQueue.main.async {
          callback(["name": url.lastPathComponent, "bytes": FlutterStandardTypedData(bytes: bytes), "pages": pages])
        }
      } catch {
        DispatchQueue.main.async { callback(self.failure("PDF")) }
      }
    }
  }

  private func readPdf(_ url: URL) throws -> Data {
    let hasScope = url.startAccessingSecurityScopedResource()
    defer { if hasScope { url.stopAccessingSecurityScopedResource() } }
    var coordinationError: NSError?
    var output: Data?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { file in
      guard let handle = try? FileHandle(forReadingFrom: file) else { return }
      defer { try? handle.close() }
      output = try? handle.read(upToCount: maxBytes + 1)
    }
    guard coordinationError == nil, let data = output, data.count <= maxBytes,
          data.starts(with: Data("%PDF-".utf8)) else { throw VaultError.pdf }
    return data
  }

  private func extractPages(_ bytes: Data) throws -> [[String: Any]] {
    guard let pdf = PDFDocument(data: bytes), !pdf.isLocked,
          (1...40).contains(pdf.pageCount) else { throw VaultError.pdf }
    return (0..<pdf.pageCount).map { index in
      autoreleasepool {
        var text = ""
        var method = "sin texto"
        if let page = pdf.page(at: index) {
          let embedded = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
          if !embedded.isEmpty {
            text = embedded
            method = "texto PDF"
          } else if let found = recognize(page), !found.isEmpty {
            text = found
            method = "Apple Vision"
          }
        }
        return ["number": index + 1, "text": String(text.prefix(65_536)), "method": method]
      }
    }
  }

  private func recognize(_ page: PDFPage) -> String? {
    let rect = page.bounds(for: .mediaBox)
    guard rect.width.isFinite, rect.height.isFinite, rect.width >= 1, rect.height >= 1 else { return nil }
    let scale = min(3, 2200 / max(rect.width, rect.height))
    let width = max(1, Int(rect.width * scale))
    let height = max(1, Int(rect.height * scale))
    guard let image = CGContext(
      data: nil, width: width, height: height, bitsPerComponent: 8,
      bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    image.setFillColor(UIColor.white.cgColor)
    image.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
    image.scaleBy(x: scale, y: scale)
    page.draw(with: .mediaBox, to: image)
    guard let pixels = image.makeImage() else { return nil }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = ["es-ES", "en-US"]
    request.usesLanguageCorrection = false
    guard (try? VNImageRequestHandler(cgImage: pixels, options: [:]).perform([request])) != nil else { return nil }
    return request.results?.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
  }

  private func viewPdf(_ bytes: Data, result: FlutterResult) {
    guard bytes.count <= maxBytes, let pdf = PDFDocument(data: bytes), let presenter else {
      result(failure("PDF"))
      return
    }
    let sheet = UIViewController()
    sheet.title = "Documento original"
    sheet.navigationItem.rightBarButtonItem = UIBarButtonItem(
      title: "Cerrar", image: nil,
      primaryAction: UIAction { [weak sheet] _ in sheet?.dismiss(animated: true) },
      menu: nil
    )
    let pdfView = PDFView(frame: .zero)
    pdfView.document = pdf
    pdfView.autoScales = true
    pdfView.backgroundColor = .systemBackground
    pdfView.translatesAutoresizingMaskIntoConstraints = false
    sheet.view.addSubview(pdfView)
    NSLayoutConstraint.activate([
      pdfView.leadingAnchor.constraint(equalTo: sheet.view.leadingAnchor),
      pdfView.trailingAnchor.constraint(equalTo: sheet.view.trailingAnchor),
      pdfView.topAnchor.constraint(equalTo: sheet.view.safeAreaLayoutGuide.topAnchor),
      pdfView.bottomAnchor.constraint(equalTo: sheet.view.bottomAnchor),
    ])
    presenter.present(UINavigationController(rootViewController: sheet), animated: true)
    result(nil)
  }
}

private enum VaultError: Error { case key, pdf }
