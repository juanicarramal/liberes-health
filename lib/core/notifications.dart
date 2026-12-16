import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

/// Method channel for notification operations.
const _notificationChannel = MethodChannel('ar.liberes.health/notifications');

/// Notification permission status.
enum NotificationPermission {
  /// Permission not yet requested.
  undetermined,
  /// Permission denied by user.
  denied,
  /// Permission granted.
  granted,
  /// Provisional permission (iOS 12+).
  provisional,
}

/// Notification trigger type.
enum NotificationTriggerType {
  /// Single notification at a specific date/time.
  once,
  /// Daily recurring notification.
  daily,
  /// Weekly recurring notification on specific weekdays.
  weekly,
  /// Monthly recurring notification.
  monthly,
}

/// Notification trigger configuration.
class NotificationTrigger {
  const NotificationTrigger({
    required this.type,
    this.dateTime,
    this.weekdays,
    this.hour = 0,
    this.minute = 0,
    this.timezone,
  });

  final NotificationTriggerType type;
  final DateTime? dateTime;
  final List<int>? weekdays; // 1=Sunday, 7=Saturday
  final int hour;
  final int minute;
  final String? timezone; // IANA timezone identifier

  Map<String, Object?> toJson() => {
        'type': type.name,
        'dateTime': dateTime?.toIso8601String(),
        'weekdays': weekdays,
        'hour': hour,
        'minute': minute,
        'timezone': timezone,
      };
}

/// Notification payload for scheduling.
class NotificationRequest {
  const NotificationRequest({
    required this.id,
    required this.title,
    required this.body,
    required this.trigger,
    this.payload,
    this.categoryIdentifier,
    this.sound = true,
    this.badge = 0,
  });

  final String id;
  final String title;
  final String body;
  final NotificationTrigger trigger;
  final Map<String, String>? payload;
  final String? categoryIdentifier;
  final bool sound;
  final int badge;

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'trigger': trigger.toJson(),
        'payload': payload,
        'categoryIdentifier': categoryIdentifier,
        'sound': sound,
        'badge': badge,
      };
}

/// Interface for local notification management.
abstract interface class NotificationService {
  /// Requests notification permissions.
  Future<NotificationPermission> requestPermission();

  /// Gets current permission status.
  Future<NotificationPermission> getPermissionStatus();

  /// Schedules a local notification.
  Future<void> schedule(NotificationRequest request);

  /// Cancels a scheduled notification by ID.
  Future<void> cancel(String id);

  /// Cancels all scheduled notifications.
  Future<void> cancelAll();

  /// Gets all pending notification requests.
  Future<List<NotificationRequest>> getPending();

  /// Gets delivered notifications (recent).
  Future<List<NotificationRequest>> getDelivered();

  /// Removes delivered notifications by IDs.
  Future<void> removeDelivered(List<String> ids);
}

/// Default implementation using platform channel.
class NotificationServiceImpl implements NotificationService {
  @override
  Future<NotificationPermission> requestPermission() async {
    final result = await _notificationChannel.invokeMethod<String>('requestPermission');
    return _parsePermission(result);
  }

  @override
  Future<NotificationPermission> getPermissionStatus() async {
    final result = await _notificationChannel.invokeMethod<String>('getPermissionStatus');
    return _parsePermission(result);
  }

  @override
  Future<void> schedule(NotificationRequest request) async {
    await _notificationChannel.invokeMethod<void>('schedule', request.toJson());
  }

  @override
  Future<void> cancel(String id) async {
    await _notificationChannel.invokeMethod<void>('cancel', {'id': id});
  }

  @override
  Future<void> cancelAll() async {
    await _notificationChannel.invokeMethod<void>('cancelAll');
  }

  @override
  Future<List<NotificationRequest>> getPending() async {
    final result = await _notificationChannel.invokeListMethod<dynamic>('getPending');
    if (result == null) return [];
    return result.map((e) => _fromJson(e as Map<dynamic, dynamic>)).toList();
  }

  @override
  Future<List<NotificationRequest>> getDelivered() async {
    final result = await _notificationChannel.invokeListMethod<dynamic>('getDelivered');
    if (result == null) return [];
    return result.map((e) => _fromJson(e as Map<dynamic, dynamic>)).toList();
  }

  @override
  Future<void> removeDelivered(List<String> ids) async {
    await _notificationChannel.invokeMethod<void>('removeDelivered', {'ids': ids});
  }

  NotificationPermission _parsePermission(String? value) {
    return switch (value) {
      'granted' => NotificationPermission.granted,
      'denied' => NotificationPermission.denied,
      'provisional' => NotificationPermission.provisional,
      _ => NotificationPermission.undetermined,
    };
  }

  NotificationRequest _fromJson(Map<dynamic, dynamic> json) {
    final triggerJson = Map<String, Object?>.from(json['trigger'] as Map);
    final trigger = NotificationTrigger(
      type: NotificationTriggerType.values.byName(triggerJson['type'] as String),
      dateTime: triggerJson['dateTime'] != null
          ? DateTime.parse(triggerJson['dateTime'] as String)
          : null,
      weekdays: (triggerJson['weekdays'] as List?)?.cast<int>(),
      hour: triggerJson['hour'] as int? ?? 0,
      minute: triggerJson['minute'] as int? ?? 0,
      timezone: triggerJson['timezone'] as String?,
    );

    return NotificationRequest(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      trigger: trigger,
      payload: (json['payload'] as Map?)?.cast<String, String>(),
      categoryIdentifier: json['categoryIdentifier'] as String?,
      sound: json['sound'] as bool? ?? true,
      badge: json['badge'] as int? ?? 0,
    );
  }
}

/// Service locator for notifications.
final notificationsProvider = Provider<NotificationService>((ref) {
  return NotificationServiceImpl();
});

/// Helper extensions for medication and routine reminders.
extension MedicationReminder on Record {
  /// Creates a notification request for this medication.
  NotificationRequest? toMedicationReminder({
    required DateTime time,
    NotificationTriggerType recurrence = NotificationTriggerType.daily,
    List<int>? weekdays,
    String? timezone,
  }) {
    if (kind != Kind.medication) return null;
    final name = text('name');
    final detail = text('detail');
    return NotificationRequest(
      id: 'medication-$id',
      title: 'Hora de tu medicación',
      body: '$name${detail.isNotEmpty ? ' · $detail' : ''}',
      trigger: NotificationTrigger(
        type: recurrence,
        hour: time.hour,
        minute: time.minute,
        weekdays: weekdays,
        timezone: timezone,
      ),
      payload: {
        'type': 'medication',
        'recordId': id,
      },
      categoryIdentifier: 'MEDICATION_REMINDER',
    );
  }
}

extension RoutineReminder on Record {
  /// Creates a notification request for this routine.
  NotificationRequest? toRoutineReminder({
    required DateTime time,
    NotificationTriggerType recurrence = NotificationTriggerType.daily,
    List<int>? weekdays,
    String? timezone,
  }) {
    if (kind != Kind.routine) return null;
    final title = text('title');
    final exercise = text('exercise');
    return NotificationRequest(
      id: 'routine-$id',
      title: 'Hora de entrenar',
      body: '$title · $exercise',
      trigger: NotificationTrigger(
        type: recurrence,
        hour: time.hour,
        minute: time.minute,
        weekdays: weekdays,
        timezone: timezone,
      ),
      payload: {
        'type': 'routine',
        'recordId': id,
      },
      categoryIdentifier: 'ROUTINE_REMINDER',
    );
  }
}

extension CustomReminder on Record {
  /// Creates a custom notification request.
  static NotificationRequest create({
    required String id,
    required String title,
    required String body,
    required DateTime time,
    NotificationTriggerType recurrence = NotificationTriggerType.once,
    List<int>? weekdays,
    String? timezone,
    Map<String, String>? payload,
  }) {
    return NotificationRequest(
      id: 'custom-$id',
      title: title,
      body: body,
      trigger: NotificationTrigger(
        type: recurrence,
        dateTime: recurrence == NotificationTriggerType.once ? time : null,
        hour: time.hour,
        minute: time.minute,
        weekdays: weekdays,
        timezone: timezone,
      ),
      payload: {'type': 'custom', ...?payload},
      categoryIdentifier: 'CUSTOM_REMINDER',
    );
  }
}