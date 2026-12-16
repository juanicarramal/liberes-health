import Foundation
import Flutter
import UserNotifications

/// Manages local notifications for Liberes Health on iOS.
///
/// Uses UserNotifications framework with proper timezone support,
/// permission handling, and category-based actions.
@objc class NotificationManager: NSObject, FlutterPlugin {
  private let center = UNUserNotificationCenter.current()
  private var flutterResult: FlutterResult?

  /// Registers the method channel handler on the given registrar.
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "ar.liberes.health/notifications",
      binaryMessenger: registrar.messenger()
    )
    let instance = NotificationManager()
    registrar.addMethodCallDelegate(instance, channel: channel)

    // Set delegate for handling notification interactions
    UNUserNotificationCenter.current().delegate = instance
  }

  // MARK: - Method Channel Handler

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "requestPermission":
      requestPermission(result)
    case "getPermissionStatus":
      getPermissionStatus(result)
    case "schedule":
      guard let args = call.arguments as? [String: Any] else {
        result(FlutterError(code: "INVALID_ARGS", message: "Expected dictionary", details: nil))
        return
      }
      scheduleNotification(args, result)
    case "cancel":
      guard let args = call.arguments as? [String: Any],
            let id = args["id"] as? String else {
        result(FlutterError(code: "INVALID_ARGS", message: "Expected id string", details: nil))
        return
      }
      cancelNotification(id, result)
    case "cancelAll":
      cancelAllNotifications(result)
    case "getPending":
      getPendingNotifications(result)
    case "getDelivered":
      getDeliveredNotifications(result)
    case "removeDelivered":
      guard let args = call.arguments as? [String: Any],
            let ids = args["ids"] as? [String] else {
        result(FlutterError(code: "INVALID_ARGS", message: "Expected ids array", details: nil))
        return
      }
      removeDeliveredNotifications(ids, result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Permission Handling

  private func requestPermission(_ result: @escaping FlutterResult) {
    center.requestAuthorization(options: [.alert, .sound, .badge, .provisional]) { granted, error in
      DispatchQueue.main.async {
        if let error = error {
          result(FlutterError(code: "PERMISSION_ERROR", message: error.localizedDescription, details: nil))
          return
        }
        self.getPermissionStatus(result)
      }
    }
  }

  private func getPermissionStatus(_ result: @escaping FlutterResult) {
    center.getNotificationSettings { settings in
      DispatchQueue.main.async {
        let status: String
        switch settings.authorizationStatus {
        case .authorized: status = "granted"
        case .denied: status = "denied"
        case .provisional: status = "provisional"
        case .notDetermined: status = "undetermined"
        case .ephemeral: status = "undetermined"
        @unknown default: status = "undetermined"
        }
        result(status)
      }
    }
  }

  // MARK: - Notification Scheduling

  private func scheduleNotification(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard let id = args["id"] as? String,
          let title = args["title"] as? String,
          let body = args["body"] as? String,
          let triggerDict = args["trigger"] as? [String: Any],
          let typeString = triggerDict["type"] as? String,
          let triggerType = NotificationTriggerType(rawValue: typeString) else {
      result(FlutterError(code: "INVALID_ARGS", message: "Missing required fields", details: nil))
      return
    }

    let payload = args["payload"] as? [String: String]
    let categoryIdentifier = args["categoryIdentifier"] as? String
    let sound = args["sound"] as? Bool ?? true
    let badge = args["badge"] as? Int ?? 0

    // Parse trigger
    let trigger: UNNotificationTrigger
    let timezone = triggerDict["timezone"] as? String

    switch triggerType {
    case .once:
      guard let dateTimeString = triggerDict["dateTime"] as? String,
            let dateTime = ISO8601DateFormatter().date(from: dateTimeString) else {
        result(FlutterError(code: "INVALID_ARGS", message: "Invalid dateTime for once trigger", details: nil))
        return
      }
      trigger = createDateTrigger(from: dateTime, timezone: timezone)

    case .daily:
      let hour = triggerDict["hour"] as? Int ?? 0
      let minute = triggerDict["minute"] as? Int ?? 0
      trigger = createCalendarTrigger(hour: hour, minute: minute, timezone: timezone)

    case .weekly:
      let hour = triggerDict["hour"] as? Int ?? 0
      let minute = triggerDict["minute"] as? Int ?? 0
      let weekdays = triggerDict["weekdays"] as? [Int] ?? []
      trigger = createWeeklyTrigger(hour: hour, minute: minute, weekdays: weekdays, timezone: timezone)

    case .monthly:
      let hour = triggerDict["hour"] as? Int ?? 0
      let minute = triggerDict["minute"] as? Int ?? 0
      trigger = createMonthlyTrigger(hour: hour, minute: minute, timezone: timezone)
    }

    // Create content
    let content = UNMutableNotificationContent()
    // Health data must not be exposed on a locked screen by default.
    // The full context remains in the local payload for the app after unlock.
    content.title = "Recordatorio de Liberes Health"
    content.body = "Tenés un recordatorio pendiente."
    content.sound = sound ? .default : nil
    content.badge = NSNumber(value: badge)
    if let categoryIdentifier = categoryIdentifier {
      content.categoryIdentifier = categoryIdentifier
    }
    if let payload = payload {
      content.userInfo = payload
    }

    // iOS calendar triggers represent one weekday per request. Replacing a
    // stable reminder therefore removes and recreates all of its weekday
    // children instead of silently keeping only the first day.
    let weekdays = triggerDict["weekdays"] as? [Int] ?? []
    let identifiers: [(String, UNNotificationTrigger)] =
      triggerType == .weekly && weekdays.count > 1
        ? weekdays.map { weekday in
            let child = createWeeklyTrigger(
              hour: triggerDict["hour"] as? Int ?? 0,
              minute: triggerDict["minute"] as? Int ?? 0,
              weekdays: [weekday],
              timezone: timezone
            )
            return ("\(id)-weekday-\(weekday)", child)
          }
        : [(id, trigger)]

    center.removePendingNotificationRequests(
      withIdentifiers: identifiers.map(\.0) + [id]
    )
    var remaining = identifiers.count
    var firstError: Error?
    for (identifier, childTrigger) in identifiers {
      let request = UNNotificationRequest(
        identifier: identifier,
        content: content,
        trigger: childTrigger
      )
      center.add(request) { error in
        if let error, firstError == nil { firstError = error }
        remaining -= 1
        guard remaining == 0 else { return }
        DispatchQueue.main.async {
          if let firstError {
            result(FlutterError(
              code: "SCHEDULE_ERROR",
              message: firstError.localizedDescription,
              details: nil
            ))
          } else {
            result(nil)
          }
        }
      }
    }
  }

  // MARK: - Trigger Creation

  private func createDateTrigger(from date: Date, timezone: String?) -> UNNotificationTrigger {
    var components = Calendar.current.dateComponents(
      [.year, .month, .day, .hour, .minute, .second],
      from: date
    )
    if let timezone = timezone, let tz = TimeZone(identifier: timezone) {
      components.timeZone = tz
    }
    return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
  }

  private func createCalendarTrigger(hour: Int, minute: Int, timezone: String?) -> UNNotificationTrigger {
    var components = DateComponents()
    components.hour = hour
    components.minute = minute
    if let timezone = timezone, let tz = TimeZone(identifier: timezone) {
      components.timeZone = tz
    }
    return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
  }

  private func createWeeklyTrigger(hour: Int, minute: Int, weekdays: [Int], timezone: String?) -> UNNotificationTrigger {
    // iOS doesn't have direct weekly trigger, so we create multiple daily triggers
    // for each weekday. This is handled by scheduling multiple notifications.
    // For simplicity, we'll use the first weekday or create a daily trigger if none specified.
    var components = DateComponents()
    components.hour = hour
    components.minute = minute
    if !weekdays.isEmpty {
      // iOS weekday: 1=Sunday, 2=Monday, ..., 7=Saturday
      components.weekday = weekdays.first
    }
    if let timezone = timezone, let tz = TimeZone(identifier: timezone) {
      components.timeZone = tz
    }
    return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
  }

  private func createMonthlyTrigger(hour: Int, minute: Int, timezone: String?) -> UNNotificationTrigger {
    var components = DateComponents()
    components.hour = hour
    components.minute = minute
    components.day = 1 // First day of month
    if let timezone = timezone, let tz = TimeZone(identifier: timezone) {
      components.timeZone = tz
    }
    return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
  }

  // MARK: - Cancellation

  private func cancelNotification(_ id: String, _ result: @escaping FlutterResult) {
    center.getPendingNotificationRequests { requests in
      let ids = requests.map(\.identifier).filter {
        $0 == id || $0.hasPrefix("\(id)-weekday-")
      }
      self.center.removePendingNotificationRequests(withIdentifiers: ids)
      self.center.removeDeliveredNotifications(withIdentifiers: [id] + ids)
    }
    result(nil)
  }

  private func cancelAllNotifications(_ result: @escaping FlutterResult) {
    center.removeAllPendingNotificationRequests()
    center.removeAllDeliveredNotifications()
    result(nil)
  }

  // MARK: - Queries

  private func getPendingNotifications(_ result: @escaping FlutterResult) {
    center.getPendingNotificationRequests { requests in
      DispatchQueue.main.async {
        let array = requests.map { self.notificationToDict($0) }
        result(array)
      }
    }
  }

  private func getDeliveredNotifications(_ result: @escaping FlutterResult) {
    center.getDeliveredNotifications { notifications in
      DispatchQueue.main.async {
        let array = notifications.map { self.notificationToDict($0.request) }
        result(array)
      }
    }
  }

  private func removeDeliveredNotifications(_ ids: [String], _ result: @escaping FlutterResult) {
    center.removeDeliveredNotifications(withIdentifiers: ids)
    result(nil)
  }

  // MARK: - Serialization

  private func notificationToDict(_ request: UNNotificationRequest) -> [String: Any] {
    var dict: [String: Any] = [
      "id": request.identifier,
      "title": request.content.title,
      "body": request.content.body,
      "sound": request.content.sound != nil,
      "badge": request.content.badge?.intValue ?? 0,
    ]

    if let categoryIdentifier = request.content.categoryIdentifier as String? {
      dict["categoryIdentifier"] = categoryIdentifier
    }

    if !request.content.userInfo.isEmpty {
      dict["payload"] = request.content.userInfo
    }

    // Serialize trigger
    if let trigger = request.trigger {
      dict["trigger"] = triggerToDict(trigger)
    }

    return dict
  }

  private func triggerToDict(_ trigger: UNNotificationTrigger) -> [String: Any] {
    if let calendarTrigger = trigger as? UNCalendarNotificationTrigger {
      var dict: [String: Any] = ["type": "calendar"]
      let components = calendarTrigger.dateComponents

      if let date = Calendar.current.date(from: components) {
        dict["dateTime"] = ISO8601DateFormatter().string(from: date)
      }

      if let hour = components.hour { dict["hour"] = hour }
      if let minute = components.minute { dict["minute"] = minute }
      if let weekday = components.weekday { dict["weekday"] = weekday }
      if let day = components.day { dict["day"] = day }
      if let timeZone = components.timeZone?.identifier { dict["timezone"] = timeZone }
      dict["repeats"] = calendarTrigger.repeats

      return dict
    } else if let timeIntervalTrigger = trigger as? UNTimeIntervalNotificationTrigger {
      return [
        "type": "timeInterval",
        "timeInterval": timeIntervalTrigger.timeInterval,
        "repeats": timeIntervalTrigger.repeats,
      ]
    }
    return ["type": "unknown"]
  }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationManager: UNUserNotificationCenterDelegate {
  /// Handles notification delivery while app is in foreground.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    // Show banner and play sound even when app is in foreground
    completionHandler([.banner, .sound, .badge])
  }

  /// Handles user interaction with notification.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    // Handle notification tap/action here if needed
    // The payload is in response.notification.request.content.userInfo
    completionHandler()
  }
}

// MARK: - Trigger Type Enum

private enum NotificationTriggerType: String {
  case once
  case daily
  case weekly
  case monthly
}
