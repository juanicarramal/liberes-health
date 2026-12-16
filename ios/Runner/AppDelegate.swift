import Flutter
import HealthKit
import ImageIO
import LocalAuthentication
import PDFKit
import Security
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private let worker = DispatchQueue(label: "ar.liberes.health.documents")
  private let maxBytes = 12 * 1024 * 1024
  private var pendingPicker: FlutterResult?
  private weak var activePicker: UIDocumentPickerViewController?
  private var importGeneration = 0
  private var presentationGeneration = 0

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
    importGeneration += 1
    presentationGeneration += 1
    activePicker = nil
    let callback = pendingPicker
    pendingPicker = nil
    callback?(nil)
    let scene = note.object as? UIWindowScene
    scene?.windows.first(where: \.isKeyWindow)?.rootViewController?.dismiss(animated: false)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let vaultChannel = FlutterMethodChannel(
      name: "ar.liberes.health/vault",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    vaultChannel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "APP", message: nil, details: nil))
        return
      }
      switch call.method {
      case "unlock": self.authenticate(result)
      case "selectDocument": self.selectDocument(result)
      case "viewDocument":
        guard let arguments = call.arguments as? [String: Any],
              let bytes = arguments["bytes"] as? FlutterStandardTypedData else {
          result(self.failure("DOCUMENT"))
          return
        }
        self.viewDocument(bytes.data, page: arguments["page"] as? Int ?? 1, result: result)
      default: result(FlutterMethodNotImplemented)
      }
    }

    // Register HealthKit channel
    let healthKitManager = HealthKitManager()
    let healthKitChannel = FlutterMethodChannel(
      name: "ar.liberes.health/healthkit",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    healthKitChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "isAvailable": healthKitManager.isAvailable(call, result)
      case "requestAuthorization": healthKitManager.requestAuthorization(call, result)
      case "getAuthorizationStatus": healthKitManager.getAuthorizationStatus(call, result)
      case "querySamples": healthKitManager.querySamples(call, result)
      case "queryWorkouts": healthKitManager.queryWorkouts(call, result)
      case "enableBackgroundDelivery": healthKitManager.enableBackgroundDelivery(call, result)
      case "disableBackgroundDelivery": healthKitManager.disableBackgroundDelivery(call, result)
      case "getDeviceUuid": healthKitManager.getDeviceUuid(call, result)
      default: result(FlutterMethodNotImplemented)
      }
    }

    // Register notification channel
    if let registrar = engineBridge.applicationRegistrar as? FlutterPluginRegistrar {
        NotificationManager.register(with: registrar)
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

  private func selectDocument(_ result: @escaping FlutterResult) {
    guard pendingPicker == nil, let presenter else {
      result(failure("PICKER"))
      return
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf, .jpeg, .png, .heic, .heif], asCopy: false)
    picker.allowsMultipleSelection = false
    picker.delegate = self
    importGeneration += 1
    pendingPicker = result
    activePicker = picker
    presenter.present(picker, animated: true)
  }

  private func finishImport(_ generation: Int, value: Any?) {
    guard generation == importGeneration else { return }
    let callback = pendingPicker
    pendingPicker = nil
    callback?(value)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard activePicker === controller else { return }
    activePicker = nil
    finishImport(importGeneration, value: nil)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard activePicker === controller, pendingPicker != nil else { return }
    activePicker = nil
    let generation = importGeneration
    guard let url = urls.first else {
      finishImport(generation, value: nil)
      return
    }
    worker.async {
      do {
        let bytes = try self.readDocument(url)
        let pages = try self.extractDocument(bytes)
        DispatchQueue.main.async {
          self.finishImport(generation, value: [
            "name": url.lastPathComponent, "bytes": FlutterStandardTypedData(bytes: bytes), "pages": pages,
          ])
        }
      } catch {
        DispatchQueue.main.async {
          self.finishImport(generation, value: self.failure("DOCUMENT"))
        }
      }
    }
  }

  private func readDocument(_ url: URL) throws -> Data {
    let hasScope = url.startAccessingSecurityScopedResource()
    defer { if hasScope { url.stopAccessingSecurityScopedResource() } }
    var coordinationError: NSError?
    var output: Data?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { file in
      guard let handle = try? FileHandle(forReadingFrom: file) else { return }
      defer { try? handle.close() }
      do {
        var buffer = Data()
        while buffer.count <= maxBytes {
          guard let chunk = try handle.read(upToCount: min(256 * 1024, maxBytes + 1 - buffer.count)),
                !chunk.isEmpty else { break }
          buffer.append(chunk)
        }
        output = buffer
      } catch {
        return
      }
    }
    guard coordinationError == nil, let data = output, !data.isEmpty,
          data.count <= maxBytes else { throw VaultError.document }
    return data
  }

  private func extractDocument(_ bytes: Data) throws -> [[String: Any]] {
    if bytes.starts(with: Data("%PDF-".utf8)) { return try extractPages(bytes) }
    let pixels = try imageThumbnail(bytes, limit: 3000)
    let text = recognize(pixels) ?? ""
    return [["number": 1, "text": String(text.prefix(65_536)), "method": text.isEmpty ? "sin texto" : "Apple Vision"]]
  }

  private func imageThumbnail(_ bytes: Data, limit: Int) throws -> CGImage {
    let options = [kCGImageSourceShouldCache: false] as CFDictionary
    guard let source = CGImageSourceCreateWithData(bytes as CFData, options),
          CGImageSourceGetCount(source) == 1,
          let identifier = CGImageSourceGetType(source),
          let type = UTType(identifier as String),
          [UTType.jpeg, .png, .heic, .heif].contains(type),
          let metadata = CGImageSourceCopyPropertiesAtIndex(source, 0, options) as? [String: Any],
          let width = metadata[kCGImagePropertyPixelWidth as String] as? Int,
          let height = metadata[kCGImagePropertyPixelHeight as String] as? Int,
          (1...20_000).contains(width), (1...20_000).contains(height),
          width * height <= 80_000_000 else { throw VaultError.document }
    let thumbnailOptions: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: limit,
    ]
    guard let pixels = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
      throw VaultError.document
    }
    return pixels
  }

  private func extractPages(_ bytes: Data) throws -> [[String: Any]] {
    guard let pdf = PDFDocument(data: bytes), !pdf.isLocked,
          (1...40).contains(pdf.pageCount) else { throw VaultError.document }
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

    return recognize(pixels)
  }

  private func recognize(_ pixels: CGImage) -> String? {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    if let supported = try? request.supportedRecognitionLanguages() {
      let spanish = supported.first { $0 == "es-ES" } ?? supported.first { $0.hasPrefix("es") }
      let preferred = [spanish, supported.contains("en-US") ? "en-US" : nil].compactMap { $0 }
      if !preferred.isEmpty { request.recognitionLanguages = preferred }
    }
    request.usesLanguageCorrection = false
    guard (try? VNImageRequestHandler(cgImage: pixels, options: [:]).perform([request])) != nil else { return nil }

    // Vision can return each column of a printed row as a separate observation.
    let observations = (request.results ?? []).sorted { $0.boundingBox.midY > $1.boundingBox.midY }
    var rows: [[VNRecognizedTextObservation]] = []
    for observation in observations {
      let box = observation.boundingBox
      if let last = rows.last?.first?.boundingBox,
         abs(last.midY - box.midY) <= min(last.height, box.height) * 0.4 {
        rows[rows.count - 1].append(observation)
      } else {
        rows.append([observation])
      }
    }
    return rows.map { row in
      row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
        .compactMap { $0.topCandidates(1).first?.string }
        .joined(separator: "\t")
    }.joined(separator: "\n")
  }

  private func viewDocument(_ bytes: Data, page: Int, result: @escaping FlutterResult) {
    guard bytes.count <= maxBytes, let presenter else {
      result(failure("DOCUMENT"))
      return
    }
    if bytes.starts(with: Data("%PDF-".utf8)) {
      guard let pdf = PDFDocument(data: bytes), !pdf.isLocked else {
        result(failure("DOCUMENT"))
        return
      }
      let pdfView = PDFView(frame: .zero)
      pdfView.document = pdf
      pdfView.autoScales = true
      pdfView.backgroundColor = .systemBackground
      presentOriginal(pdfView, from: presenter) {
        if page > 0, page <= pdf.pageCount, let target = pdf.page(at: page - 1) {
          pdfView.go(to: target)
        }
      }
      result(nil)
      return
    }

    let generation = presentationGeneration
    worker.async {
      let pixels = try? self.imageThumbnail(bytes, limit: 3500)
      DispatchQueue.main.async {
        guard generation == self.presentationGeneration, self.presenter === presenter else {
          result(nil)
          return
        }
        guard let pixels else {
          result(self.failure("DOCUMENT"))
          return
        }
        self.presentOriginal(OriginalImageView(image: UIImage(cgImage: pixels)), from: presenter)
        result(nil)
      }
    }
  }

  private func presentOriginal(
    _ original: UIView, from presenter: UIViewController, completion: (() -> Void)? = nil
  ) {
    let sheet = UIViewController()
    sheet.title = "Documento original"
    sheet.navigationItem.rightBarButtonItem = UIBarButtonItem(
      title: "Cerrar", image: nil,
      primaryAction: UIAction { [weak sheet] _ in sheet?.dismiss(animated: true) },
      menu: nil
    )
    original.translatesAutoresizingMaskIntoConstraints = false
    sheet.view.backgroundColor = .systemBackground
    sheet.view.addSubview(original)
    NSLayoutConstraint.activate([
      original.leadingAnchor.constraint(equalTo: sheet.view.leadingAnchor),
      original.trailingAnchor.constraint(equalTo: sheet.view.trailingAnchor),
      original.topAnchor.constraint(equalTo: sheet.view.safeAreaLayoutGuide.topAnchor),
      original.bottomAnchor.constraint(equalTo: sheet.view.bottomAnchor),
    ])
    presenter.present(UINavigationController(rootViewController: sheet), animated: true, completion: completion)
  }
}

private enum VaultError: Error { case key, document }

private final class OriginalImageView: UIScrollView, UIScrollViewDelegate {
  private let imageView: UIImageView

  init(image: UIImage) {
    imageView = UIImageView(image: image)
    super.init(frame: .zero)
    delegate = self
    minimumZoomScale = 1
    maximumZoomScale = 5
    backgroundColor = .systemBackground
    imageView.contentMode = .scaleAspectFit
    imageView.isAccessibilityElement = true
    imageView.accessibilityLabel = "Imagen original"
    imageView.translatesAutoresizingMaskIntoConstraints = false
    addSubview(imageView)
    NSLayoutConstraint.activate([
      imageView.leadingAnchor.constraint(equalTo: contentLayoutGuide.leadingAnchor),
      imageView.trailingAnchor.constraint(equalTo: contentLayoutGuide.trailingAnchor),
      imageView.topAnchor.constraint(equalTo: contentLayoutGuide.topAnchor),
      imageView.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor),
      imageView.widthAnchor.constraint(equalTo: frameLayoutGuide.widthAnchor),
      imageView.heightAnchor.constraint(equalTo: frameLayoutGuide.heightAnchor),
    ])
  }

  required init?(coder: NSCoder) { return nil }

  func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }
}
