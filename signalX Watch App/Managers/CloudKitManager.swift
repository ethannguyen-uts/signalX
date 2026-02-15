import Foundation
import CloudKit

@MainActor
final class CloudKitManager {
    static let shared = CloudKitManager()

    private let container = CKContainer(identifier: "iCloud.ethan.signalX")
    private var database: CKDatabase { container.publicCloudDatabase }

    private init() {}

    // MARK: - Family Group

    func createGroup(name: String) async throws -> FamilyGroup {
        let group = FamilyGroup(name: name, inviteCode: FamilyGroup.generateInviteCode())
        let record = group.toRecord()
        let saved = try await database.save(record)
        return FamilyGroup(record: saved)!
    }

    func fetchGroup(byInviteCode code: String) async throws -> FamilyGroup? {
        let predicate = NSPredicate(format: "inviteCode == %@", code.uppercased())
        let query = CKQuery(recordType: FamilyGroup.recordType, predicate: predicate)
        let (results, _) = try await database.records(matching: query, resultsLimit: 1)
        guard let (_, result) = results.first else { return nil }
        let record = try result.get()
        return FamilyGroup(record: record)
    }

    func fetchGroup(byID id: String) async throws -> FamilyGroup? {
        let recordID = CKRecord.ID(recordName: id)
        let record = try await database.record(for: recordID)
        return FamilyGroup(record: record)
    }

    func addMemberToGroup(groupID: CKRecord.ID, memberID: String) async throws {
        let record = try await database.record(for: groupID)
        var memberIDs = record["memberIDs"] as? [String] ?? []
        if !memberIDs.contains(memberID) {
            memberIDs.append(memberID)
            record["memberIDs"] = memberIDs
            _ = try await database.save(record)
        }
    }

    func removeMemberFromGroup(groupID: String, memberID: String) async throws {
        let recordID = CKRecord.ID(recordName: groupID)
        let record = try await database.record(for: recordID)
        var memberIDs = record["memberIDs"] as? [String] ?? []
        memberIDs.removeAll { $0 == memberID }
        record["memberIDs"] = memberIDs
        _ = try await database.save(record)
    }

    // MARK: - Member

    func createMember(displayName: String, groupID: String) async throws -> Member {
        let member = Member(displayName: displayName, groupID: groupID)
        let record = member.toRecord()
        let saved = try await database.save(record)
        return Member(record: saved)!
    }

    func fetchMembers(forGroupID groupID: String) async throws -> [Member] {
        let predicate = NSPredicate(format: "groupID == %@", groupID)
        let query = CKQuery(recordType: Member.recordType, predicate: predicate)
        let (results, _) = try await database.records(matching: query)
        return results.compactMap { _, result in
            guard let record = try? result.get() else { return nil }
            return Member(record: record)
        }
    }

    func deleteMember(id: CKRecord.ID) async throws {
        try await database.deleteRecord(withID: id)
    }

    // MARK: - Heart Rate

    func saveHeartRate(userID: String, heartRate: Double, groupID: String) async throws {
        let entry = HeartRateEntry(userID: userID, heartRate: heartRate, groupID: groupID)
        let record = entry.toRecord()
        _ = try await database.save(record)
    }

    func fetchLatestHeartRates(forGroupID groupID: String) async throws -> [HeartRateEntry] {
        let predicate = NSPredicate(format: "groupID == %@", groupID)
        let query = CKQuery(recordType: HeartRateEntry.recordType, predicate: predicate)
        query.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        let (results, _) = try await database.records(matching: query, resultsLimit: 50)

        let entries = results.compactMap { _, result -> HeartRateEntry? in
            guard let record = try? result.get() else { return nil }
            return HeartRateEntry(record: record)
        }

        // Return only the latest entry per user
        var latestByUser: [String: HeartRateEntry] = [:]
        for entry in entries {
            if latestByUser[entry.userID] == nil {
                latestByUser[entry.userID] = entry
            }
        }
        return Array(latestByUser.values).sorted { $0.timestamp > $1.timestamp }
    }
}
