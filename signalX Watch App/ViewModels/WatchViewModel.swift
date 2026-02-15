import Foundation
import Observation
import CloudKit

@Observable
@MainActor
final class WatchViewModel {
    var familyHeartRates: [HeartRateEntry] = []
    var members: [Member] = []
    var errorMessage: String?

    let heartRateManager = HeartRateManager()
    private let cloudKit = CloudKitManager.shared
    private let userDefaults = UserDefaultsManager.shared

    private var uploadTimer: Timer?
    private var pollTimer: Timer?
    private var lastUploadedBPM: Double = 0
    private var lastUploadTime: Date = .distantPast

    var isSetUp: Bool { userDefaults.isSetUp }
    var displayName: String { userDefaults.displayName ?? "Unknown" }

    // MARK: - Setup

    func joinGroup(name: String, inviteCode: String) async -> Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let trimmedCode = inviteCode.trimmingCharacters(in: .whitespaces).uppercased()
        guard !trimmedName.isEmpty, !trimmedCode.isEmpty else {
            errorMessage = "Enter name and code."
            return false
        }
        do {
            guard let group = try await cloudKit.fetchGroup(byInviteCode: trimmedCode) else {
                errorMessage = "Invalid invite code."
                return false
            }
            let groupIDString = group.id.recordName
            let member = try await cloudKit.createMember(displayName: trimmedName, groupID: groupIDString)
            try await cloudKit.addMemberToGroup(groupID: group.id, memberID: member.id.recordName)

            userDefaults.groupID = groupIDString
            userDefaults.groupRecordName = groupIDString
            userDefaults.displayName = trimmedName
            userDefaults.memberID = member.id.recordName
            userDefaults.memberRecordName = member.id.recordName
            return true
        } catch {
            errorMessage = "Join failed: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Monitoring

    func startSession() async {
        await heartRateManager.startMonitoring()
        startUploadTimer()
        startPollingTimer()
        await pollFamilyData()
    }

    func stopSession() async {
        await heartRateManager.stopMonitoring()
        uploadTimer?.invalidate()
        uploadTimer = nil
        pollTimer?.invalidate()
        pollTimer = nil
    }

    private func startUploadTimer() {
        uploadTimer?.invalidate()
        uploadTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.uploadHeartRateIfNeeded()
            }
        }
    }

    private func startPollingTimer() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.pollFamilyData()
            }
        }
    }

    private func uploadHeartRateIfNeeded() async {
        let bpm = heartRateManager.currentHeartRate
        guard bpm > 0,
              let groupID = userDefaults.groupID,
              let memberID = userDefaults.memberID else { return }

        let timeSinceLastUpload = Date().timeIntervalSince(lastUploadTime)
        let bpmChange = abs(bpm - lastUploadedBPM)

        guard timeSinceLastUpload >= 15 || bpmChange >= 2 else { return }

        do {
            try await cloudKit.saveHeartRate(userID: memberID, heartRate: bpm, groupID: groupID)
            lastUploadedBPM = bpm
            lastUploadTime = Date()
        } catch {
            // Silently fail, will retry next cycle
        }
    }

    func pollFamilyData() async {
        guard let groupID = userDefaults.groupID else { return }
        do {
            familyHeartRates = try await cloudKit.fetchLatestHeartRates(forGroupID: groupID)
            members = try await cloudKit.fetchMembers(forGroupID: groupID)
        } catch {
            // Silently fail, will retry next poll
        }
    }

    func memberName(for userID: String) -> String {
        members.first(where: { $0.id.recordName == userID })?.displayName ?? "Unknown"
    }
}
