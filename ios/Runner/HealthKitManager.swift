import Foundation
import HealthKit
import Flutter

/// HealthKit manager for Liberes Health iOS app.
/// Handles authorization, queries, and background delivery for HealthKit data.
@objc class HealthKitManager: NSObject {
    private let healthStore = HKHealthStore()
    private let workerQueue = DispatchQueue(label: "ar.liberes.health.healthkit", qos: .userInitiated)

    // MARK: - Data Type Mapping

    private struct DataTypeConfig {
        let quantityType: HKQuantityType?
        let categoryType: HKCategoryType?
        let isQuantity: Bool
        let isCategory: Bool
        let isWorkout: Bool
        let unit: HKUnit
    }

    private lazy var dataTypeMap: [String: DataTypeConfig] = [
        "bodyMass": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .bodyMass),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.gramUnit(with: .kilo)
        ),
        "sleepAnalysis": DataTypeConfig(
            quantityType: nil,
            categoryType: HKCategoryType.categoryType(forIdentifier: .sleepAnalysis),
            isQuantity: false,
            isCategory: true,
            isWorkout: false,
            unit: HKUnit.minute()
        ),
        "stepCount": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .stepCount),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.count()
        ),
        "activeEnergyBurned": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.kilocalorie()
        ),
        "basalEnergyBurned": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .basalEnergyBurned),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.kilocalorie()
        ),
        "heartRate": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .heartRate),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.count().unitDivided(by: HKUnit.minute())
        ),
        "heartRateVariability": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.secondUnit(with: .milli)
        ),
        "distanceWalkingRunning": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.meter()
        ),
        "flightsClimbed": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .flightsClimbed),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.count()
        ),
        "appleExerciseTime": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .appleExerciseTime),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.minute()
        ),
        "appleStandHours": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .appleStandTime),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.minute()
        ),
        "vo2Max": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .vo2Max),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit(from: "ml/kg/min")
        ),
        "restingHeartRate": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .restingHeartRate),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.count().unitDivided(by: HKUnit.minute())
        ),
        "walkingHeartRateAverage": DataTypeConfig(
            quantityType: HKQuantityType.quantityType(forIdentifier: .walkingHeartRateAverage),
            categoryType: nil,
            isQuantity: true,
            isCategory: false,
            isWorkout: false,
            unit: HKUnit.count().unitDivided(by: HKUnit.minute())
        ),
        "workouts": DataTypeConfig(
            quantityType: nil,
            categoryType: nil,
            isQuantity: false,
            isCategory: false,
            isWorkout: true,
            unit: HKUnit.count()
        ),
    ]

    // MARK: - Public Methods (Flutter Method Channel compatible)

    /// Check if HealthKit is available on this device.
    @objc func isAvailable(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        result(HKHealthStore.isHealthDataAvailable())
    }

    /// Request authorization for specified data types.
    @objc func requestAuthorization(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard HKHealthStore.isHealthDataAvailable() else {
            result(FlutterError(code: "UNAVAILABLE", message: "HealthKit no disponible en este dispositivo.", details: nil))
            return
        }

        guard let dataTypes = call.arguments as? [String] else {
            result(FlutterError(code: "INVALID_ARGS", message: "Se esperaba array de tipos de datos.", details: nil))
            return
        }

        var readTypes = Set<HKObjectType>()
        var writeTypes = Set<HKSampleType>()

        for typeId in dataTypes {
            guard let config = dataTypeMap[typeId] else { continue }
            if config.isQuantity, let qType = config.quantityType {
                readTypes.insert(qType)
            }
            if config.isCategory, let cType = config.categoryType {
                readTypes.insert(cType)
            }
            if config.isWorkout {
                readTypes.insert(HKObjectType.workoutType())
            }
            // Only write for bodyMass (weight) and workouts if user manually enters them
            if typeId == "bodyMass", let qType = config.quantityType {
                writeTypes.insert(qType)
            }
            if typeId == "workouts" {
                writeTypes.insert(HKObjectType.workoutType())
            }
        }

        healthStore.requestAuthorization(toShare: writeTypes, read: readTypes) { success, error in
            if let error = error {
                result(FlutterError(code: "AUTH_ERROR", message: error.localizedDescription, details: nil))
            } else {
                result(success)
            }
        }
    }

    /// Get current authorization status for specified data types.
    @objc func getAuthorizationStatus(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard HKHealthStore.isHealthDataAvailable() else {
            result(FlutterError(code: "UNAVAILABLE", message: "HealthKit no disponible en este dispositivo.", details: nil))
            return
        }

        guard let dataTypes = call.arguments as? [String] else {
            result(FlutterError(code: "INVALID_ARGS", message: "Se esperaba array de tipos de datos.", details: nil))
            return
        }

        var statusMap: [String: String] = [:]

        for typeId in dataTypes {
            guard let config = dataTypeMap[typeId] else { continue }
            var status: HKAuthorizationStatus = .notDetermined

            if config.isQuantity, let qType = config.quantityType {
                status = healthStore.authorizationStatus(for: qType)
            } else if config.isCategory, let cType = config.categoryType {
                status = healthStore.authorizationStatus(for: cType)
            } else if config.isWorkout {
                status = healthStore.authorizationStatus(for: HKObjectType.workoutType())
            }

            let statusString: String
            switch status {
            case .notDetermined: statusString = "notDetermined"
            case .sharingDenied: statusString = "denied"
            case .sharingAuthorized: statusString = "authorized"
            @unknown default: statusString = "unknown"
            }
            statusMap[typeId] = statusString
        }
        result(statusMap)
    }

    /// Query samples for a data type within date range.
    @objc func querySamples(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let typeId = args["typeId"] as? String,
              let startTimestamp = (args["startDate"] as? NSNumber)?.doubleValue,
              let endTimestamp = (args["endDate"] as? NSNumber)?.doubleValue else {
            result(FlutterError(code: "INVALID_ARGS", message: "Argumentos requeridos: typeId, startDate, endDate.", details: nil))
            return
        }

        let startDate = Date(timeIntervalSince1970: startTimestamp / 1000)
        let endDate = Date(timeIntervalSince1970: endTimestamp / 1000)
        let limit = args["limit"] as? Int ?? HKObjectQueryNoLimit

        guard HKHealthStore.isHealthDataAvailable(),
              let config = dataTypeMap[typeId] else {
            result(FlutterError(code: "INVALID_TYPE", message: "Tipo de dato no válido.", details: nil))
            return
        }

        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        if config.isQuantity, let qType = config.quantityType {
            let query = HKSampleQuery(sampleType: qType, predicate: predicate, limit: limit, sortDescriptors: [sortDescriptor]) { _, samples, error in
                if let error = error {
                    result(FlutterError(code: "QUERY_ERROR", message: error.localizedDescription, details: nil))
                    return
                }
                let mapped = (samples as? [HKQuantitySample] ?? []).map { self.mapQuantitySample($0, typeId: typeId) }
                result(mapped)
            }
            healthStore.execute(query)
        } else if config.isCategory, let cType = config.categoryType {
            let query = HKSampleQuery(sampleType: cType, predicate: predicate, limit: limit, sortDescriptors: [sortDescriptor]) { _, samples, error in
                if let error = error {
                    result(FlutterError(code: "QUERY_ERROR", message: error.localizedDescription, details: nil))
                    return
                }
                let mapped = (samples as? [HKCategorySample] ?? []).map { self.mapCategorySample($0, typeId: typeId) }
                result(mapped)
            }
            healthStore.execute(query)
        } else if config.isWorkout {
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: limit, sortDescriptors: [sortDescriptor]) { _, samples, error in
                if let error = error {
                    result(FlutterError(code: "QUERY_ERROR", message: error.localizedDescription, details: nil))
                    return
                }
                let mapped = (samples as? [HKWorkout] ?? []).map { self.mapWorkout($0) }
                result(mapped)
            }
            healthStore.execute(query)
        } else {
            result(FlutterError(code: "INVALID_TYPE", message: "Tipo de dato no válido.", details: nil))
        }
    }

    /// Query workouts within date range.
    @objc func queryWorkouts(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard HKHealthStore.isHealthDataAvailable() else {
            result(FlutterError(code: "UNAVAILABLE", message: "HealthKit no disponible en este dispositivo.", details: nil))
            return
        }

        guard let args = call.arguments as? [String: Any],
              let startTimestamp = (args["startDate"] as? NSNumber)?.doubleValue,
              let endTimestamp = (args["endDate"] as? NSNumber)?.doubleValue else {
            result(FlutterError(code: "INVALID_ARGS", message: "Argumentos requeridos: startDate, endDate.", details: nil))
            return
        }

        let startDate = Date(timeIntervalSince1970: startTimestamp / 1000)
        let endDate = Date(timeIntervalSince1970: endTimestamp / 1000)
        let limit = args["limit"] as? Int ?? HKObjectQueryNoLimit

        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: limit, sortDescriptors: [sortDescriptor]) { _, samples, error in
            if let error = error {
                result(FlutterError(code: "QUERY_ERROR", message: error.localizedDescription, details: nil))
                return
            }
            let mapped = (samples as? [HKWorkout] ?? []).map { self.mapWorkout($0) }
            result(mapped)
        }
        healthStore.execute(query)
    }

    /// Enable background delivery for data types.
    @objc func enableBackgroundDelivery(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard HKHealthStore.isHealthDataAvailable() else {
            result(FlutterError(code: "UNAVAILABLE", message: "HealthKit no disponible en este dispositivo.", details: nil))
            return
        }

        guard let dataTypes = call.arguments as? [String] else {
            result(FlutterError(code: "INVALID_ARGS", message: "Se esperaba array de tipos de datos.", details: nil))
            return
        }

        var errors: [String] = []

        for typeId in dataTypes {
            guard let config = dataTypeMap[typeId] else { continue }

            if config.isQuantity, let qType = config.quantityType {
                healthStore.enableBackgroundDelivery(for: qType, frequency: .immediate) { success, error in
                    if !success, let error = error {
                        errors.append("\(typeId): \(error.localizedDescription)")
                    }
                }
            } else if config.isCategory, let cType = config.categoryType {
                healthStore.enableBackgroundDelivery(for: cType, frequency: .immediate) { success, error in
                    if !success, let error = error {
                        errors.append("\(typeId): \(error.localizedDescription)")
                    }
                }
            }
        }

        // Small delay to allow async operations to complete
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if errors.isEmpty {
                result(true)
            } else {
                result(FlutterError(code: "BG_DELIVERY_ERROR", message: errors.joined(separator: "; "), details: nil))
            }
        }
    }

    /// Disable background delivery for data types.
    @objc func disableBackgroundDelivery(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        guard HKHealthStore.isHealthDataAvailable() else {
            result(FlutterError(code: "UNAVAILABLE", message: "HealthKit no disponible en este dispositivo.", details: nil))
            return
        }

        guard let dataTypes = call.arguments as? [String] else {
            result(FlutterError(code: "INVALID_ARGS", message: "Se esperaba array de tipos de datos.", details: nil))
            return
        }

        var errors: [String] = []

        for typeId in dataTypes {
            guard let config = dataTypeMap[typeId] else { continue }

            if config.isQuantity, let qType = config.quantityType {
                healthStore.disableBackgroundDelivery(for: qType) { success, error in
                    if !success, let error = error {
                        errors.append("\(typeId): \(error.localizedDescription)")
                    }
                }
            } else if config.isCategory, let cType = config.categoryType {
                healthStore.disableBackgroundDelivery(for: cType) { success, error in
                    if !success, let error = error {
                        errors.append("\(typeId): \(error.localizedDescription)")
                    }
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if errors.isEmpty {
                result(true)
            } else {
                result(FlutterError(code: "BG_DELIVERY_ERROR", message: errors.joined(separator: "; "), details: nil))
            }
        }
    }

    /// Get device UUID for source identification.
    @objc func getDeviceUuid(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        // Use the vendor identifier as a stable device ID
        let uuid = UIDevice.current.identifierForVendor?.uuidString
        result(uuid)
    }

    // MARK: - Sample Mapping

    private func mapQuantitySample(_ sample: HKQuantitySample, typeId: String) -> [String: Any] {
        guard let config = dataTypeMap[typeId] else { return [:] }
        let quantity = sample.quantity
        let value = quantity.doubleValue(for: config.unit)

        return [
            "uuid": sample.uuid.uuidString,
            "dataType": typeId,
            "value": value,
            "unit": config.unit.unitString,
            "startDate": ISO8601DateFormatter().string(from: sample.startDate),
            "endDate": ISO8601DateFormatter().string(from: sample.endDate),
            "sourceName": sample.sourceRevision.source.name,
            "sourceBundleId": sample.sourceRevision.source.bundleIdentifier,
            "deviceUuid": sample.device?.localIdentifier ?? "",
            "metadata": sample.metadata ?? [:],
        ]
    }

    private func mapCategorySample(_ sample: HKCategorySample, typeId: String) -> [String: Any] {
        return [
            "uuid": sample.uuid.uuidString,
            "dataType": typeId,
            "value": sample.value,
            "startDate": ISO8601DateFormatter().string(from: sample.startDate),
            "endDate": ISO8601DateFormatter().string(from: sample.endDate),
            "sourceName": sample.sourceRevision.source.name,
            "sourceBundleId": sample.sourceRevision.source.bundleIdentifier,
            "deviceUuid": sample.device?.localIdentifier ?? "",
            "metadata": sample.metadata ?? [:],
        ]
    }

    private func mapWorkout(_ workout: HKWorkout) -> [String: Any] {
        // Query associated heart rate samples for this workout
        let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
        let predicate = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        var heartRateSamples: [[String: Any]] = []
        let group = DispatchGroup()

        group.enter()
        let hrQuery = HKSampleQuery(
            sampleType: heartRateType,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [sortDescriptor]
        ) { _, samples, _ in
            heartRateSamples = (samples as? [HKQuantitySample] ?? []).map { sample in
                let config = self.dataTypeMap["heartRate"]!
                let value = sample.quantity.doubleValue(for: config.unit)
                return [
                    "uuid": sample.uuid.uuidString,
                    "dataType": "heartRate",
                    "value": value,
                    "unit": config.unit.unitString,
                    "startDate": ISO8601DateFormatter().string(from: sample.startDate),
                    "endDate": ISO8601DateFormatter().string(from: sample.endDate),
                    "sourceName": sample.sourceRevision.source.name,
                    "sourceBundleId": sample.sourceRevision.source.bundleIdentifier,
                    "deviceUuid": sample.device?.localIdentifier ?? "",
                    "metadata": sample.metadata ?? [:],
                ]
            }
            group.leave()
        }
        healthStore.execute(hrQuery)

        // Wait for heart rate query to complete (with timeout)
        _ = group.wait(timeout: .now() + 5)

        var result: [String: Any] = [
            "uuid": workout.uuid.uuidString,
            "dataType": "workouts",
            "workoutActivityType": workout.workoutActivityType.rawValue,
            "startDate": ISO8601DateFormatter().string(from: workout.startDate),
            "endDate": ISO8601DateFormatter().string(from: workout.endDate),
            "duration": workout.duration,
            "sourceName": workout.sourceRevision.source.name,
            "sourceBundleId": workout.sourceRevision.source.bundleIdentifier,
            "deviceUuid": workout.device?.localIdentifier ?? "",
            "metadata": workout.metadata ?? [:],
            "heartRateSamples": heartRateSamples,
            "deviceMotionSamples": [],
        ]

        if let energy = workout.totalEnergyBurned {
            result["totalEnergyBurned"] = energy.doubleValue(for: HKUnit.kilocalorie())
            result["totalEnergyBurnedUnit"] = "kcal"
        }
        if let distance = workout.totalDistance {
            result["totalDistance"] = distance.doubleValue(for: HKUnit.meter())
            result["totalDistanceUnit"] = "m"
        }

        return result
    }
}
