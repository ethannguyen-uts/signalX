import Foundation

@MainActor
final class UserDefaultsManager {
    static let shared = UserDefaultsManager()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let groupID = "signalX_groupID"
        static let groupRecordName = "signalX_groupRecordName"
        static let displayName = "signalX_displayName"
        static let memberID = "signalX_memberID"
        static let memberRecordName = "signalX_memberRecordName"
    }

    private init() {}

    var groupID: String? {
        get { defaults.string(forKey: Keys.groupID) }
        set { defaults.set(newValue, forKey: Keys.groupID) }
    }

    var groupRecordName: String? {
        get { defaults.string(forKey: Keys.groupRecordName) }
        set { defaults.set(newValue, forKey: Keys.groupRecordName) }
    }

    var displayName: String? {
        get { defaults.string(forKey: Keys.displayName) }
        set { defaults.set(newValue, forKey: Keys.displayName) }
    }

    var memberID: String? {
        get { defaults.string(forKey: Keys.memberID) }
        set { defaults.set(newValue, forKey: Keys.memberID) }
    }

    var memberRecordName: String? {
        get { defaults.string(forKey: Keys.memberRecordName) }
        set { defaults.set(newValue, forKey: Keys.memberRecordName) }
    }

    var isSetUp: Bool {
        groupID != nil && memberID != nil
    }

    func clear() {
        groupID = nil
        groupRecordName = nil
        displayName = nil
        memberID = nil
        memberRecordName = nil
    }
}
