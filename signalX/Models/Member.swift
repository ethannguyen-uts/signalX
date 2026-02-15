import Foundation
import CloudKit

struct Member: Identifiable, Sendable {
    static let recordType = "Member"

    let id: CKRecord.ID
    var displayName: String
    var groupID: String

    init(id: CKRecord.ID = CKRecord.ID(), displayName: String, groupID: String) {
        self.id = id
        self.displayName = displayName
        self.groupID = groupID
    }

    init?(record: CKRecord) {
        guard let displayName = record["displayName"] as? String,
              let groupID = record["groupID"] as? String else { return nil }
        self.id = record.recordID
        self.displayName = displayName
        self.groupID = groupID
    }

    func toRecord() -> CKRecord {
        let record = CKRecord(recordType: Self.recordType, recordID: id)
        record["displayName"] = displayName
        record["groupID"] = groupID
        return record
    }
}
