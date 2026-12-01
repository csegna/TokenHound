import Foundation
import UserNotifications

@MainActor
enum UsageNotifications {

    static func requestPermission() async throws -> Bool {

        try await UNUserNotificationCenter.current()
            .requestAuthorization(
                options: [.alert, .sound, .badge]
            )
    }

    static func check(_ usage: UsageData) async {

        let settings = await UNUserNotificationCenter
            .current()
            .notificationSettings()

        guard settings.authorizationStatus == .authorized ||
              settings.authorizationStatus == .provisional
        else { return }

        if isFresh(usage.updatedAt) {

            await checkLimit(
                usage.primaryLimit,
                provider: "OpenAI",
                window: "5-hour"
            )

            await checkLimit(
                usage.secondaryLimit,
                provider: "OpenAI",
                window: "Weekly"
            )
        }

        if let claude = usage.claude,
           isFresh(claude.limitsUpdatedAt) {

            await checkLimit(
                claude.primaryLimit,
                provider: "Claude",
                window: "5-hour"
            )

            await checkLimit(
                claude.secondaryLimit,
                provider: "Claude",
                window: "Weekly"
            )
        }
    }

    private static func isFresh(
        _ timestamp: String?
    ) -> Bool {

        guard let timestamp else { return false }

        let formatter = ISO8601DateFormatter()

        formatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        var date = formatter.date(from: timestamp)

        if date == nil {

            formatter.formatOptions = [
                .withInternetDateTime
            ]

            date = formatter.date(from: timestamp)
        }

        guard let date else { return false }

        let age = Date().timeIntervalSince(date)

        return age >= 0 && age <= 1800
    }

    private static func checkLimit(
        _ limit: UsageLimit?,
        provider: String,
        window: String
    ) async {

        guard let limit,
              limit.resetDate > Date(),
              limit.usedPercent >= 80
        else { return }

        let threshold: Int

        if limit.usedPercent >= 100 {
            threshold = 100
        } else if limit.usedPercent >= 95 {
            threshold = 95
        } else {
            threshold = 80
        }

        let key = "notification.\(provider).\(window)"

        let reset = Int(limit.resetsAt)

        let identifier = "\(key).\(reset).\(threshold)"

        for higher in [80, 95, 100] where higher > threshold {

            if NotificationLedger.contains(
                "\(key).\(reset).\(higher)"
            ) {
                return
            }
        }

        guard NotificationLedger.claim(identifier) else {
            return
        }

        let content = UNMutableNotificationContent()

        switch threshold {

        case 100:
            content.title = "\(provider) limit reached"

        case 95:
            content.title = "\(provider) limit almost reached"

        default:
            content.title = "\(provider) usage warning"
        }

        content.body =
            "\(window) usage: \(Int(limit.usedPercent))%. " +
            "\(Int(limit.remainingPercent))% remaining."

        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: nil
        )

        do {

            try await UNUserNotificationCenter
                .current()
                .add(request)

        } catch {

            NotificationLedger.release(identifier)

            print("Usage notification failed:", error)
        }
    }

    static func sendTest() async throws {

        print(
            "Notification ledger test:",
            NotificationLedger.selfTest()
                ? "PASSED"
                : "FAILED"
        )

        let content = UNMutableNotificationContent()

        content.title = "TokenHound"

        content.body =
            "Your usage notifications are working."

        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "tokenhound-test",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(
                timeInterval: 5,
                repeats: false
            )
        )

        try await UNUserNotificationCenter
            .current()
            .add(request)
    }
}
