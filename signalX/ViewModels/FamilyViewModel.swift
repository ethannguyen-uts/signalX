import Foundation
import Observation

@Observable
@MainActor
final class FamilyViewModel {
    var groupName = ""
    var inviteCode = ""
    var displayName = ""
    var errorMessage: String?
    var isLoading = false

    var currentGroup: FamilyGroup?
    var members: [Member] = []

    private let cloudKit = CloudKitManager.shared
    private let userDefaults = UserDefaultsManager.shared

    var isSetUp: Bool { userDefaults.isSetUp }

    func loadExistingGroup() async {
        guard let groupRecordName = userDefaults.groupRecordName else { return }
        do {
            currentGroup = try await cloudKit.fetchGroup(byID: groupRecordName)
            if let groupID = userDefaults.groupID {
                members = try await cloudKit.fetchMembers(forGroupID: groupID)
            }
        } catch {
            errorMessage = "Failed to load group: \(error.localizedDescription)"
        }
    }

    func createGroup() async {
        guard !groupName.trimmingCharacters(in: .whitespaces).isEmpty,
              !displayName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter a group name and your name."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let group = try await cloudKit.createGroup(name: groupName.trimmingCharacters(in: .whitespaces))
            let groupIDString = group.id.recordName
            let member = try await cloudKit.createMember(
                displayName: displayName.trimmingCharacters(in: .whitespaces),
                groupID: groupIDString
            )
            try await cloudKit.addMemberToGroup(groupID: group.id, memberID: member.id.recordName)

            userDefaults.groupID = groupIDString
            userDefaults.groupRecordName = groupIDString
            userDefaults.displayName = displayName.trimmingCharacters(in: .whitespaces)
            userDefaults.memberID = member.id.recordName
            userDefaults.memberRecordName = member.id.recordName

            currentGroup = group
            members = [member]
        } catch {
            errorMessage = "Failed to create group: \(error.localizedDescription)"
        }
        isLoading = false
    }

    func joinGroup() async {
        guard !inviteCode.trimmingCharacters(in: .whitespaces).isEmpty,
              !displayName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter an invite code and your name."
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            guard let group = try await cloudKit.fetchGroup(byInviteCode: inviteCode.trimmingCharacters(in: .whitespaces).uppercased()) else {
                errorMessage = "No group found with that invite code."
                isLoading = false
                return
            }
            let groupIDString = group.id.recordName
            let member = try await cloudKit.createMember(
                displayName: displayName.trimmingCharacters(in: .whitespaces),
                groupID: groupIDString
            )
            try await cloudKit.addMemberToGroup(groupID: group.id, memberID: member.id.recordName)

            userDefaults.groupID = groupIDString
            userDefaults.groupRecordName = groupIDString
            userDefaults.displayName = displayName.trimmingCharacters(in: .whitespaces)
            userDefaults.memberID = member.id.recordName
            userDefaults.memberRecordName = member.id.recordName

            currentGroup = group
            members = try await cloudKit.fetchMembers(forGroupID: groupIDString)
        } catch {
            errorMessage = "Failed to join group: \(error.localizedDescription)"
        }
        isLoading = false
    }

    func leaveGroup() async {
        isLoading = true
        do {
            if let memberRecordName = userDefaults.memberRecordName {
                let memberRecordID = CloudKit.CKRecord.ID(recordName: memberRecordName)
                try await cloudKit.deleteMember(id: memberRecordID)
            }
            if let groupID = userDefaults.groupID, let memberID = userDefaults.memberID {
                try await cloudKit.removeMemberFromGroup(groupID: groupID, memberID: memberID)
            }
        } catch {
            // Best-effort cleanup
        }
        userDefaults.clear()
        currentGroup = nil
        members = []
        isLoading = false
    }

    func refreshMembers() async {
        guard let groupID = userDefaults.groupID else { return }
        do {
            members = try await cloudKit.fetchMembers(forGroupID: groupID)
        } catch {
            errorMessage = "Failed to refresh members: \(error.localizedDescription)"
        }
    }
}
