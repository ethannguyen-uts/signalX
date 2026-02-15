import Foundation
import CloudKit

struct FamilyGroup: Identifiable, Sendable {
    static let recordType = "FamilyGroup"

    let id: CKRecord.ID
    var name: String
    var inviteCode: String
    var memberIDs: [String]

    init(id: CKRecord.ID = CKRecord.ID(), name: String, inviteCode: String, memberIDs: [String] = []) {
        self.id = id
        self.name = name
        self.inviteCode = inviteCode
        self.memberIDs = memberIDs
    }

    init?(record: CKRecord) {
        guard let name = record["name"] as? String,
              let inviteCode = record["inviteCode"] as? String else { return nil }
        self.id = record.recordID
        self.name = name
        self.inviteCode = inviteCode
        self.memberIDs = record["memberIDs"] as? [String] ?? []
    }

    func toRecord() -> CKRecord {
        let record = CKRecord(recordType: Self.recordType, recordID: id)
        record["name"] = name
        record["inviteCode"] = inviteCode
        record["memberIDs"] = memberIDs
        return record
    }

    static func generateInviteCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }
}
