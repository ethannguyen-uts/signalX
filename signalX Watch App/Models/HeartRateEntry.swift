import Foundation
import CloudKit

struct HeartRateEntry: Identifiable, Sendable {
    static let recordType = "HeartRateEntry"

    let id: CKRecord.ID
    var userID: String
    var heartRate: Double
    var timestamp: Date
    var groupID: String

    init(id: CKRecord.ID = CKRecord.ID(), userID: String, heartRate: Double, timestamp: Date = Date(), groupID: String) {
        self.id = id
        self.userID = userID
        self.heartRate = heartRate
        self.timestamp = timestamp
        self.groupID = groupID
    }

    init?(record: CKRecord) {
        guard let userID = record["userID"] as? String,
              let heartRate = record["heartRate"] as? Double,
              let timestamp = record["timestamp"] as? Date,
              let groupID = record["groupID"] as? String else { return nil }
        self.id = record.recordID
        self.userID = userID
        self.heartRate = heartRate
        self.timestamp = timestamp
        self.groupID = groupID
    }

    func toRecord() -> CKRecord {
        let record = CKRecord(recordType: Self.recordType, recordID: id)
        record["userID"] = userID
        record["heartRate"] = heartRate
        record["timestamp"] = timestamp
        record["groupID"] = groupID
        return record
    }

    var zone: HeartRateZone {
        HeartRateZone.from(bpm: heartRate)
    }
}

enum HeartRateZone: Sendable {
    case normal
    case elevated
    case high

    static func from(bpm: Double) -> HeartRateZone {
        switch bpm {
        case ..<100: return .normal
        case 100..<140: return .elevated
        default: return .high
        }
    }

    var color: String {
        switch self {
        case .normal: return "green"
        case .elevated: return "yellow"
        case .high: return "red"
        }
    }
}
