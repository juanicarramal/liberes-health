import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ledger.dart';
import 'models.dart';

/// HealthKit data types that can be requested.
enum HealthKitDataType {
  /// Body mass (weight) in kg.
  bodyMass('bodyMass', 'Peso corporal', 'kg'),

  /// Sleep analysis (in bed, asleep, awake, core, deep, REM).
  sleepAnalysis('sleepAnalysis', 'Sueño', 'minutos'),

  /// Step count.
  stepCount('stepCount', 'Pasos', 'pasos'),

  /// Active energy burned in kcal.
  activeEnergyBurned('activeEnergyBurned', 'Energía activa', 'kcal'),

  /// Basal energy burned in kcal.
  basalEnergyBurned('basalEnergyBurned', 'Energía basal', 'kcal'),

  /// Heart rate in bpm.
  heartRate('heartRate', 'Frecuencia cardíaca', 'bpm'),

  /// Heart rate variability in ms.
  heartRateVariability('heartRateVariability', 'Variabilidad FC', 'ms'),

  /// Walking + running distance in meters.
  distanceWalkingRunning('distanceWalkingRunning', 'Distancia caminando/corriendo', 'm'),

  /// Flights climbed.
  flightsClimbed('flightsClimbed', 'Pisos subidos', 'pisos'),

  /// Exercise time in minutes.
  appleExerciseTime('appleExerciseTime', 'Tiempo de ejercicio', 'min'),

  /// Stand hours.
  // HealthKit's HKQuantityTypeIdentifier.appleStandTime is measured in
  // minutes; the UI must not relabel it as hours without conversion.
  appleStandHours('appleStandHours', 'Tiempo de pie', 'min'),

  /// VO2 max in ml/kg/min.
  vo2Max('vo2Max', 'VO2 máx', 'ml/kg/min'),

  /// Resting heart rate in bpm.
  restingHeartRate('restingHeartRate', 'FC en reposo', 'bpm'),

  /// Walking heart rate average in bpm.
  walkingHeartRateAverage('walkingHeartRateAverage', 'FC caminando', 'bpm'),

  /// Workouts (HKWorkout).
  workouts('workouts', 'Entrenamientos', '');

  const HealthKitDataType(this.id, this.label, this.unit);

  final String id;
  final String label;
  final String unit;
}

/// Authorization status for a HealthKit data type.
enum HealthKitAuthorizationStatus {
  /// Not yet determined (user hasn't been asked).
  notDetermined,

  /// User denied access.
  denied,

  /// User granted access.
  authorized,

  /// User granted access for some but not all requested types (category/quantity).
  partiallyAuthorized,
}

/// A HealthKit sample with metadata.
abstract interface class HealthKitSample {
  /// Unique identifier for this sample.
  String get uuid;

  /// The data type this sample represents.
  HealthKitDataType get dataType;

  /// Start date of the sample.
  DateTime get startDate;

  /// End date of the sample.
  DateTime get endDate;

  /// Source app/device that created this sample.
  String get sourceName;

  /// Source bundle identifier.
  String get sourceBundleId;

  /// Device UUID if available.
  String? get deviceUuid;

  /// Metadata dictionary (device info, etc.).
  Map<String, Object?> get metadata;

  /// Convert to a ledger Record.
  Record toRecord();
}

/// Quantity sample (weight, steps, heart rate, etc.).
class HealthKitQuantitySample implements HealthKitSample {
  HealthKitQuantitySample({
    required this.uuid,
    required this.dataType,
    required this.value,
    required this.unit,
    required this.startDate,
    required this.endDate,
    required this.sourceName,
    required this.sourceBundleId,
    this.deviceUuid,
    this.metadata = const {},
  });

  @override
  final String uuid;
  @override
  final HealthKitDataType dataType;
  final double value;
  final String unit;
  @override
  final DateTime startDate;
  @override
  final DateTime endDate;
  @override
  final String sourceName;
  @override
  final String sourceBundleId;
  @override
  final String? deviceUuid;
  @override
  final Map<String, Object?> metadata;

  @override
  Record toRecord() {
    final kind = _kindForDataType(dataType);
    return Record(
      id: uuid,
      kind: kind,
      date: startDate,
      origin: Origin.declared,
      fields: {
        'value': value,
        'unit': unit,
        'source': 'HealthKit',
        'sourceName': sourceName,
        'sourceBundleId': sourceBundleId,
        'deviceUuid': deviceUuid,
        'metadata': metadata,
        'endDate': endDate.toIso8601String(),
      },
    );
  }

  static Kind _kindForDataType(HealthKitDataType type) {
    return switch (type) {
      HealthKitDataType.bodyMass => Kind.weight,
      HealthKitDataType.sleepAnalysis => Kind.sleep,
      HealthKitDataType.stepCount
      || HealthKitDataType.activeEnergyBurned
      || HealthKitDataType.basalEnergyBurned
      || HealthKitDataType.distanceWalkingRunning
      || HealthKitDataType.flightsClimbed
      || HealthKitDataType.appleExerciseTime
      || HealthKitDataType.appleStandHours => Kind.session,
      HealthKitDataType.heartRate
      || HealthKitDataType.heartRateVariability
      || HealthKitDataType.vo2Max
      || HealthKitDataType.restingHeartRate
      || HealthKitDataType.walkingHeartRateAverage => Kind.biomarker,
      HealthKitDataType.workouts => Kind.session,
    };
  }
}

/// Category sample (sleep stages, etc.).
class HealthKitCategorySample implements HealthKitSample {
  HealthKitCategorySample({
    required this.uuid,
    required this.dataType,
    required this.value,
    required this.startDate,
    required this.endDate,
    required this.sourceName,
    required this.sourceBundleId,
    this.deviceUuid,
    this.metadata = const {},
  });

  @override
  final String uuid;
  @override
  final HealthKitDataType dataType;
  final int value; // Category raw value (e.g., HKCategoryValueSleepAnalysis)
  @override
  final DateTime startDate;
  @override
  final DateTime endDate;
  @override
  final String sourceName;
  @override
  final String sourceBundleId;
  @override
  final String? deviceUuid;
  @override
  final Map<String, Object?> metadata;

  @override
  Record toRecord() {
    final kind = _kindForDataType(dataType);
    return Record(
      id: uuid,
      kind: kind,
      date: startDate,
      origin: Origin.declared,
      fields: {
        'value': value,
        'category': _categoryLabel(value),
        'source': 'HealthKit',
        'sourceName': sourceName,
        'sourceBundleId': sourceBundleId,
        'deviceUuid': deviceUuid,
        'metadata': metadata,
        'endDate': endDate.toIso8601String(),
      },
    );
  }

  static Kind _kindForDataType(HealthKitDataType type) {
    return switch (type) {
      HealthKitDataType.sleepAnalysis => Kind.sleep,
      _ => Kind.session,
    };
  }

  static String _categoryLabel(int value) {
    // HKCategoryValueSleepAnalysis values
    return switch (value) {
      0 => 'enCama',
      1 => 'dormido',
      2 => 'despierto',
      3 => 'core',
      4 => 'profundo',
      5 => 'rem',
      _ => 'desconocido',
    };
  }
}

/// Workout sample.
class HealthKitWorkoutSample implements HealthKitSample {
  HealthKitWorkoutSample({
    required this.uuid,
    required this.workoutActivityType,
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.totalEnergyBurned,
    required this.totalEnergyBurnedUnit,
    required this.totalDistance,
    required this.totalDistanceUnit,
    required this.sourceName,
    required this.sourceBundleId,
    this.deviceUuid,
    this.metadata = const {},
    this.heartRateSamples = const [],
    this.deviceMotionSamples = const [],
  });

  @override
  final String uuid;
  @override
  final HealthKitDataType dataType = HealthKitDataType.workouts;
  final int workoutActivityType; // HKWorkoutActivityType raw value
  @override
  final DateTime startDate;
  @override
  final DateTime endDate;
  final double duration; // seconds
  final double totalEnergyBurned;
  final String totalEnergyBurnedUnit;
  final double? totalDistance;
  final String? totalDistanceUnit;
  @override
  final String sourceName;
  @override
  final String sourceBundleId;
  @override
  final String? deviceUuid;
  @override
  final Map<String, Object?> metadata;
  final List<HealthKitQuantitySample> heartRateSamples;
  final List<HealthKitQuantitySample> deviceMotionSamples;

  @override
  Record toRecord() {
    return Record(
      id: uuid,
      kind: Kind.session,
      date: startDate,
      origin: Origin.declared,
      fields: {
        'activityType': workoutActivityType,
        'activityTypeLabel': _activityTypeLabel(workoutActivityType),
        'durationSeconds': duration,
        'totalEnergyBurned': totalEnergyBurned,
        'totalEnergyBurnedUnit': totalEnergyBurnedUnit,
        'totalDistance': totalDistance,
        'totalDistanceUnit': totalDistanceUnit,
        'source': 'HealthKit',
        'sourceName': sourceName,
        'sourceBundleId': sourceBundleId,
        'deviceUuid': deviceUuid,
        'metadata': metadata,
        'endDate': endDate.toIso8601String(),
        'heartRateSamples': heartRateSamples.map((s) => s.toRecord().fields).toList(),
        'deviceMotionSamples': deviceMotionSamples.map((s) => s.toRecord().fields).toList(),
      },
    );
  }

  static String _activityTypeLabel(int type) {
    // Common HKWorkoutActivityType values
    return switch (type) {
      1 => 'correr',
      2 => 'caminar',
      3 => 'ciclismo',
      4 => 'nadar',
      5 => 'entrenamiento_funcional',
      6 => 'entrenamiento_fuerza',
      7 => 'yoga',
      8 => 'pilates',
      9 => 'hiit',
      10 => 'crossfit',
      11 => 'deportes',
      12 => 'otro',
      _ => 'desconocido',
    };
  }
}

/// Consent status for a data type stored locally.
class HealthKitConsent {
  HealthKitConsent({
    required this.dataType,
    required this.granted,
    required this.timestamp,
    this.revokedAt,
  });

  final HealthKitDataType dataType;
  final bool granted;
  final DateTime timestamp;
  final DateTime? revokedAt;

  bool get isActive => granted && revokedAt == null;

  Map<String, Object?> toJson() => {
        'dataType': dataType.id,
        'granted': granted,
        'timestamp': timestamp.toIso8601String(),
        'revokedAt': revokedAt?.toIso8601String(),
      };

  static HealthKitConsent fromJson(Map<String, Object?> json) {
    return HealthKitConsent(
      dataType: HealthKitDataType.values.firstWhere(
        (e) => e.id == json['dataType'],
        orElse: () => HealthKitDataType.bodyMass,
      ),
      granted: json['granted'] as bool,
      timestamp: DateTime.parse(json['timestamp'] as String),
      revokedAt: json['revokedAt'] != null
          ? DateTime.parse(json['revokedAt'] as String)
          : null,
    );
  }
}

/// Result of a HealthKit query.
class HealthKitQueryResult {
  HealthKitQueryResult({
    required this.samples,
    this.error,
  });

  final List<HealthKitSample> samples;
  final String? error;

  bool get hasError => error != null;
  bool get isEmpty => samples.isEmpty;
}

/// Interface for HealthKit platform operations.
abstract interface class HealthKitPlatform {
  /// Whether HealthKit is available on this platform.
  bool get isAvailable;

  /// Request authorization for the given data types.
  /// Returns the authorization status for each requested type.
  Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>> requestAuthorization(
    Set<HealthKitDataType> dataTypes,
  );

  /// Get current authorization status for data types.
  Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>> getAuthorizationStatus(
    Set<HealthKitDataType> dataTypes,
  );

  /// Query samples for a data type within a date range.
  Future<HealthKitQueryResult> querySamples(
    HealthKitDataType dataType, {
    required DateTime startDate,
    required DateTime endDate,
    int? limit,
    DateTime? anchorDate, // For pagination
  });

  /// Query workouts within a date range.
  Future<HealthKitQueryResult> queryWorkouts({
    required DateTime startDate,
    required DateTime endDate,
    int? limit,
  });

  /// Observe changes (background delivery).
  Future<void> enableBackgroundDelivery(Set<HealthKitDataType> dataTypes);

  /// Disable background delivery.
  Future<void> disableBackgroundDelivery(Set<HealthKitDataType> dataTypes);

  /// Get the device UUID for source identification.
  Future<String?> getDeviceUuid();
}

/// Demo/mock implementation for non-iOS platforms.
class HealthKitDemoPlatform implements HealthKitPlatform {
  @override
  bool get isAvailable => false;

  @override
  Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>> requestAuthorization(
    Set<HealthKitDataType> dataTypes,
  ) async {
    return {for (final type in dataTypes) type: HealthKitAuthorizationStatus.denied};
  }

  @override
  Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>> getAuthorizationStatus(
    Set<HealthKitDataType> dataTypes,
  ) async {
    return {for (final type in dataTypes) type: HealthKitAuthorizationStatus.denied};
  }

  @override
  Future<HealthKitQueryResult> querySamples(
    HealthKitDataType dataType, {
    required DateTime startDate,
    required DateTime endDate,
    int? limit,
    DateTime? anchorDate,
  }) async {
    return HealthKitQueryResult(
      samples: [],
      error: 'HealthKit no disponible en esta plataforma.',
    );
  }

  @override
  Future<HealthKitQueryResult> queryWorkouts({
    required DateTime startDate,
    required DateTime endDate,
    int? limit,
  }) async {
    return HealthKitQueryResult(
      samples: [],
      error: 'HealthKit no disponible en esta plataforma.',
    );
  }

  @override
  Future<void> enableBackgroundDelivery(Set<HealthKitDataType> dataTypes) async {}

  @override
  Future<void> disableBackgroundDelivery(Set<HealthKitDataType> dataTypes) async {}

  @override
  Future<String?> getDeviceUuid() async => null;
}

/// Native iOS adapter. HealthKit stays behind this boundary so the rest of
/// the app remains platform independent and testable offline.
class HealthKitIosPlatform implements HealthKitPlatform {
  static const _channel = MethodChannel('ar.liberes.health/healthkit');

  @override
  bool get isAvailable => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>>
      requestAuthorization(Set<HealthKitDataType> dataTypes) async {
    if (!isAvailable) return _denied(dataTypes);
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'requestAuthorization',
      dataTypes.map((type) => type.id).toList(),
    );
    return _statuses(dataTypes, raw);
  }

  @override
  Future<Map<HealthKitDataType, HealthKitAuthorizationStatus>>
      getAuthorizationStatus(Set<HealthKitDataType> dataTypes) async {
    if (!isAvailable) return _denied(dataTypes);
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getAuthorizationStatus',
      dataTypes.map((type) => type.id).toList(),
    );
    return _statuses(dataTypes, raw);
  }

  @override
  Future<HealthKitQueryResult> querySamples(
    HealthKitDataType dataType, {
    required DateTime startDate,
    required DateTime endDate,
    int? limit,
    DateTime? anchorDate,
  }) async {
    if (!isAvailable) {
      return HealthKitQueryResult(
        samples: const [],
        error: 'HealthKit no disponible en esta plataforma.',
      );
    }
    final raw = await _channel.invokeMethod<List<dynamic>>('querySamples', {
      'typeId': dataType.id,
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate.millisecondsSinceEpoch,
      'limit': limit,
      'anchorDate': anchorDate?.millisecondsSinceEpoch,
    });
    return HealthKitQueryResult(
      samples: (raw ?? []).map((value) => _sample(dataType, value)).toList(),
    );
  }

  @override
  Future<HealthKitQueryResult> queryWorkouts({
    required DateTime startDate,
    required DateTime endDate,
    int? limit,
  }) async {
    if (!isAvailable) {
      return HealthKitQueryResult(
        samples: const [],
        error: 'HealthKit no disponible en esta plataforma.',
      );
    }
    final raw = await _channel.invokeMethod<List<dynamic>>('queryWorkouts', {
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate.millisecondsSinceEpoch,
      'limit': limit,
    });
    return HealthKitQueryResult(
      samples: (raw ?? []).map((value) => _workout(value)).toList(),
    );
  }

  @override
  Future<void> enableBackgroundDelivery(Set<HealthKitDataType> dataTypes) {
    return _channel.invokeMethod<void>(
      'enableBackgroundDelivery',
      dataTypes.map((type) => type.id).toList(),
    );
  }

  @override
  Future<void> disableBackgroundDelivery(Set<HealthKitDataType> dataTypes) {
    return _channel.invokeMethod<void>(
      'disableBackgroundDelivery',
      dataTypes.map((type) => type.id).toList(),
    );
  }

  @override
  Future<String?> getDeviceUuid() =>
      _channel.invokeMethod<String>('getDeviceUuid');

  Map<HealthKitDataType, HealthKitAuthorizationStatus> _denied(
    Set<HealthKitDataType> types,
  ) =>
      {for (final type in types) type: HealthKitAuthorizationStatus.denied};

  Map<HealthKitDataType, HealthKitAuthorizationStatus> _statuses(
    Set<HealthKitDataType> types,
    Map<dynamic, dynamic>? raw,
  ) =>
      {
        for (final type in types)
          type: switch (raw?[type.id]?.toString()) {
            'authorized' => HealthKitAuthorizationStatus.authorized,
            'partiallyAuthorized' =>
              HealthKitAuthorizationStatus.partiallyAuthorized,
            'denied' => HealthKitAuthorizationStatus.denied,
            _ => HealthKitAuthorizationStatus.notDetermined,
          },
      };

  HealthKitSample _sample(HealthKitDataType type, dynamic raw) {
    final json = (raw as Map).cast<String, dynamic>();
    final start = DateTime.parse(json['startDate'] as String);
    final end = DateTime.parse(json['endDate'] as String);
    final common = <String, Object?>{
      'uuid': json['uuid'],
      'dataType': type.id,
      'startDate': start.toIso8601String(),
      'endDate': end.toIso8601String(),
    };
    if (type == HealthKitDataType.sleepAnalysis &&
        json['value'] is int) {
      return HealthKitCategorySample(
        uuid: json['uuid'] as String,
        dataType: type,
        value: json['value'] as int,
        startDate: start,
        endDate: end,
        sourceName: json['sourceName'] as String? ?? '',
        sourceBundleId: json['sourceBundleId'] as String? ?? '',
        deviceUuid: json['deviceUuid'] as String?,
        metadata: {...common, ..._metadata(json['metadata'])},
      );
    }
    return HealthKitQuantitySample(
      uuid: json['uuid'] as String,
      dataType: type,
      value: (json['value'] as num?)?.toDouble() ?? 0,
      unit: json['unit'] as String? ?? type.unit,
      startDate: start,
      endDate: end,
      sourceName: json['sourceName'] as String? ?? '',
      sourceBundleId: json['sourceBundleId'] as String? ?? '',
      deviceUuid: json['deviceUuid'] as String?,
      metadata: {...common, ..._metadata(json['metadata'])},
    );
  }

  HealthKitWorkoutSample _workout(dynamic raw) {
    final json = (raw as Map).cast<String, dynamic>();
    return HealthKitWorkoutSample(
      uuid: json['uuid'] as String,
      workoutActivityType: json['workoutActivityType'] as int? ?? 0,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      duration: (json['duration'] as num?)?.toDouble() ?? 0,
      totalEnergyBurned: (json['totalEnergyBurned'] as num?)?.toDouble() ?? 0,
      totalEnergyBurnedUnit: json['totalEnergyBurnedUnit'] as String? ?? 'kcal',
      totalDistance: (json['totalDistance'] as num?)?.toDouble(),
      totalDistanceUnit: json['totalDistanceUnit'] as String?,
      sourceName: json['sourceName'] as String? ?? '',
      sourceBundleId: json['sourceBundleId'] as String? ?? '',
      deviceUuid: json['deviceUuid'] as String?,
      metadata: _metadata(json['metadata']),
    );
  }

  Map<String, Object?> _metadata(dynamic value) =>
      value is Map ? value.cast<String, Object?>() : const {};
}

/// Singleton accessor for the platform implementation.
HealthKitPlatform get healthKitPlatform => _healthKitPlatform;
HealthKitPlatform _healthKitPlatform = defaultTargetPlatform == TargetPlatform.iOS
    ? HealthKitIosPlatform()
    : HealthKitDemoPlatform();

/// Service for managing HealthKit integration with the ledger.
class HealthKitService {
  HealthKitService(this.ledger);

  final Ledger ledger;

  /// Load stored consents from ledger/profile.
  Future<List<HealthKitConsent>> loadConsents() async {
    final raw = ledger.profile?.fields['healthKitConsents'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((item) => HealthKitConsent.fromJson(item.cast<String, Object?>()))
        .toList();
  }

  /// Save consent for a data type.
  Future<void> saveConsent(HealthKitConsent consent) async {
    final current = await loadConsents();
    final next = [
      ...current.where((item) => item.dataType != consent.dataType),
      consent,
    ];
    _saveConsents(next);
  }

  /// Revoke consent for a data type.
  Future<void> revokeConsent(HealthKitDataType dataType) async {
    final current = await loadConsents();
    final existing = current.where((item) => item.dataType == dataType).firstOrNull;
    if (existing == null) return;
    await saveConsent(
      HealthKitConsent(
        dataType: dataType,
        granted: existing.granted,
        timestamp: existing.timestamp,
        revokedAt: DateTime.now().toUtc(),
      ),
    );
  }

  void _saveConsents(List<HealthKitConsent> consents) {
    final profile = ledger.profile;
    final fields = {
      ...?profile?.fields,
      'healthKitConsents': consents.map((item) => item.toJson()).toList(),
    };
    ledger.save(
      Record(
        id: 'local-profile',
        kind: Kind.profile,
        date: profile?.date ?? DateTime.now(),
        origin: profile?.origin ?? Origin.declared,
        fields: fields,
      ),
    );
  }

  /// Check if we have active consent for a data type.
  Future<bool> hasConsent(HealthKitDataType dataType) async {
    final consents = await loadConsents();
    return consents.any((c) => c.dataType == dataType && c.isActive);
  }

  /// Import samples from HealthKit into the ledger.
  /// Returns count of imported records.
  Future<int> importSamples(
    HealthKitDataType dataType, {
    required DateTime startDate,
    required DateTime endDate,
    bool deduplicate = true,
  }) async {
    if (!await hasConsent(dataType)) {
      throw StateError('No hay consentimiento para $dataType');
    }

    final result = await healthKitPlatform.querySamples(
      dataType,
      startDate: startDate,
      endDate: endDate,
    );

    if (result.hasError) {
      throw StateError(result.error!);
    }

    int imported = 0;
    final existingUuids = <String>{};

    if (deduplicate) {
      // Collect existing UUIDs from ledger for this data type
      final kind = _kindForDataType(dataType);
      for (final record in ledger.records(kind)) {
        existingUuids.add(record.id);
      }
    }

    for (final sample in result.samples) {
      if (deduplicate && existingUuids.contains(sample.uuid)) {
        continue; // Skip duplicate
      }
      ledger.save(sample.toRecord());
      imported++;
    }

    return imported;
  }

  /// Import workouts from HealthKit into the ledger.
  Future<int> importWorkouts({
    required DateTime startDate,
    required DateTime endDate,
    bool deduplicate = true,
  }) async {
    if (!await hasConsent(HealthKitDataType.workouts)) {
      throw StateError('No hay consentimiento para entrenamientos');
    }

    final result = await healthKitPlatform.queryWorkouts(
      startDate: startDate,
      endDate: endDate,
    );

    if (result.hasError) {
      throw StateError(result.error!);
    }

    int imported = 0;
    final existingUuids = <String>{};

    if (deduplicate) {
      for (final record in ledger.records(Kind.session)) {
        existingUuids.add(record.id);
      }
    }

    for (final sample in result.samples) {
      if (deduplicate && existingUuids.contains(sample.uuid)) {
        continue;
      }
      ledger.save(sample.toRecord());
      imported++;
    }

    return imported;
  }

  /// Enable background delivery for authorized data types.
  Future<void> setupBackgroundDelivery() async {
    final consents = await loadConsents();
    final authorizedTypes = consents
        .where((c) => c.isActive)
        .map((c) => c.dataType)
        .toSet();

    if (authorizedTypes.isNotEmpty) {
      await healthKitPlatform.enableBackgroundDelivery(authorizedTypes);
    }
  }

  static Kind _kindForDataType(HealthKitDataType type) {
    return switch (type) {
      HealthKitDataType.bodyMass => Kind.weight,
      HealthKitDataType.sleepAnalysis => Kind.sleep,
      HealthKitDataType.stepCount
      || HealthKitDataType.activeEnergyBurned
      || HealthKitDataType.basalEnergyBurned
      || HealthKitDataType.distanceWalkingRunning
      || HealthKitDataType.flightsClimbed
      || HealthKitDataType.appleExerciseTime
      || HealthKitDataType.appleStandHours => Kind.session,
      HealthKitDataType.heartRate
      || HealthKitDataType.heartRateVariability
      || HealthKitDataType.vo2Max
      || HealthKitDataType.restingHeartRate
      || HealthKitDataType.walkingHeartRateAverage => Kind.biomarker,
      HealthKitDataType.workouts => Kind.session,
    };
  }
}
