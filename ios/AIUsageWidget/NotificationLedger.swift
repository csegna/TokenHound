import Foundation
import Security

enum NotificationLedger {

    private static let service =
        "com.personal.AIUsageWidget.notifications"

    private static func accessGroup() -> String? {

        let query: [String: Any] = [
            kSecClass as String:
                kSecClassGenericPassword,

            kSecAttrService as String:
                "com.personal.AIUsageWidget",

            kSecAttrAccount as String:
                "serverAccessKey",

            kSecReturnAttributes as String: true,

            kSecMatchLimit as String:
                kSecMatchLimitOne,

            kSecUseDataProtectionKeychain as String:
                true
        ]

        var result: CFTypeRef?

        guard SecItemCopyMatching(
            query as CFDictionary,
            &result
        ) == errSecSuccess,

        let attributes = result as? [String: Any]

        else { return nil }

        return attributes[
            kSecAttrAccessGroup as String
        ] as? String
    }

    private static func query(
        _ identifier: String,
        group: String
    ) -> [String: Any] {

        [
            kSecClass as String:
                kSecClassGenericPassword,

            kSecAttrService as String:
                service,

            kSecAttrAccount as String:
                identifier,

            kSecAttrAccessGroup as String:
                group,

            kSecUseDataProtectionKeychain as String:
                true
        ]
    }

    static func claim(_ identifier: String) -> Bool {

        guard let group = accessGroup() else {
            print("Notification ledger unavailable.")
            return false
        }

        var attributes = query(
            identifier,
            group: group
        )

        attributes[kSecValueData as String] =
            Data([1])

        attributes[kSecAttrAccessible as String] =
            kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        let status = SecItemAdd(
            attributes as CFDictionary,
            nil
        )

        if status != errSecSuccess &&
            status != errSecDuplicateItem {

            print("Notification ledger error:", status)
        }

        return status == errSecSuccess
    }

    static func contains(_ identifier: String) -> Bool {

        guard let group = accessGroup() else {
            return false
        }

        return SecItemCopyMatching(
            query(identifier, group: group) as CFDictionary,
            nil
        ) == errSecSuccess
    }

    static func release(_ identifier: String) {

        guard let group = accessGroup() else {
            return
        }

        SecItemDelete(
            query(identifier, group: group) as CFDictionary
        )
    }

    static func selfTest() -> Bool {

        let identifier = "test.\(UUID().uuidString)"

        defer {
            release(identifier)
        }

        let first = claim(identifier)
        let second = claim(identifier)

        return first && !second
    }
}
