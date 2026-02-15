import Foundation
import HealthKit
import Observation

@Observable
@MainActor
final class HeartRateManager: NSObject {
    var currentHeartRate: Double = 0
    var isMonitoring = false
    var errorMessage: String?

    private let healthStore = HKHealthStore()
    private var workoutSession: HKWorkoutSession?
    private var workoutBuilder: HKLiveWorkoutBuilder?
    private var anchorQuery: HKAnchoredObjectQuery?

    private let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)!
    private let heartRateUnit = HKUnit.count().unitDivided(by: .minute())

    func requestAuthorization() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else {
            errorMessage = "HealthKit not available"
            return false
        }
        do {
            try await healthStore.requestAuthorization(toShare: [HKQuantityType.workoutType()], read: [heartRateType])
            return true
        } catch {
            errorMessage = "HealthKit authorization failed: \(error.localizedDescription)"
            return false
        }
    }

    func startMonitoring() async {
        guard !isMonitoring else { return }

        let authorized = await requestAuthorization()
        guard authorized else { return }

        do {
            let config = HKWorkoutConfiguration()
            config.activityType = .other
            config.locationType = .unknown

            let session = try HKWorkoutSession(healthStore: healthStore, configuration: config)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: config)

            session.delegate = self
            builder.delegate = self

            self.workoutSession = session
            self.workoutBuilder = builder

            session.startActivity(with: Date())
            try await builder.beginCollection(at: Date())

            startHeartRateQuery()
            isMonitoring = true
        } catch {
            errorMessage = "Failed to start workout: \(error.localizedDescription)"
        }
    }

    func stopMonitoring() async {
        guard isMonitoring else { return }

        if let query = anchorQuery {
            healthStore.stop(query)
            anchorQuery = nil
        }

        workoutSession?.end()
        if let builder = workoutBuilder {
            try? await builder.endCollection(at: Date())
            try? await builder.finishWorkout()
        }

        workoutSession = nil
        workoutBuilder = nil
        isMonitoring = false
        currentHeartRate = 0
    }

    private func startHeartRateQuery() {
        let predicate = HKQuery.predicateForSamples(withStart: Date(), end: nil, options: .strictStartDate)
        let query = HKAnchoredObjectQuery(
            type: heartRateType,
            predicate: predicate,
            anchor: nil,
            limit: HKObjectQueryNoLimit
        ) { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processHeartRateSamples(samples)
            }
        }

        query.updateHandler = { [weak self] _, samples, _, _, _ in
            Task { @MainActor in
                self?.processHeartRateSamples(samples)
            }
        }

        healthStore.execute(query)
        anchorQuery = query
    }

    private func processHeartRateSamples(_ samples: [HKSample]?) {
        guard let quantitySamples = samples as? [HKQuantitySample],
              let latest = quantitySamples.last else { return }
        currentHeartRate = latest.quantity.doubleValue(for: heartRateUnit)
    }
}

extension HeartRateManager: @preconcurrency HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {}

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            self.errorMessage = "Workout error: \(error.localizedDescription)"
            self.isMonitoring = false
        }
    }
}

extension HeartRateManager: @preconcurrency HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {}
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
