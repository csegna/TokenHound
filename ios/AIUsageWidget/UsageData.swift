import Foundation

struct UsageLimit: Codable {
    let usedPercent: Double
    let windowDurationMins: Int
    let resetsAt: TimeInterval

    var remainingPercent: Double {
        max(0, 100 - usedPercent)
    }

    var resetDate: Date {
        Date(timeIntervalSince1970: resetsAt)
    }
}

struct DailyUsage: Codable {
    let startDate: String
    let tokens: Int64
}

struct ClaudeUsage: Codable {
    let provider: String
    let lifetimeTokens: Int64
    let peakDailyTokens: Int64
    let currentStreakDays: Int
    let longestStreakDays: Int
    let dailyUsage: [DailyUsage]

    let limitsUpdatedAt: String?
    let primaryLimit: UsageLimit?
    let secondaryLimit: UsageLimit?
}

struct UsageData: Codable {
    let updatedAt: String
    let provider: String
    let plan: String?
    let lifetimeTokens: Int64
    let peakDailyTokens: Int64
    let currentStreakDays: Int
    let longestStreakDays: Int
    let longestRunningTurnSec: Int
    let primaryLimit: UsageLimit?
    let secondaryLimit: UsageLimit?
    let availableResets: Int?
    let dailyUsage: [DailyUsage]
    let claude: ClaudeUsage?

    var combinedTokens: Int64 {
        lifetimeTokens + (claude?.lifetimeTokens ?? 0)
    }

    static func formatTokens(_ tokens: Int64) -> String {
        let value = Double(tokens)

        if value >= 1_000_000_000 {
            return String(format: "%.2fB", value / 1_000_000_000)
        }

        if value >= 1_000_000 {
            return String(format: "%.2fM", value / 1_000_000)
        }

        if value >= 1_000 {
            return String(format: "%.1fK", value / 1_000)
        }

        return String(tokens)
    }

    static func decode(_ data: Data) throws -> UsageData {
        try JSONDecoder().decode(UsageData.self, from: data)
    }
}



// MARK: - Standalone Portfolio Demo

enum DemoUsage {

    static let enabled = true

    static func snapshot() -> UsageData? {

        let now = Date()
        let calendar = Calendar.current

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        let timestamp = ISO8601DateFormatter()
            .string(from: now)

        func history(seed: Int) -> [[String: Any]] {

            (0..<30).compactMap { index in

                guard let date = calendar.date(
                    byAdding: .day,
                    value: index - 29,
                    to: now
                ) else { return nil }

                let tokens = index == 24
                    ? 0
                    : 1_000_000 +
                      ((index * seed + 13) % 75) * 1_000_000

                return [
                    "startDate": formatter.string(from: date),
                    "tokens": tokens
                ]
            }
        }

        func limit(
            _ percent: Int,
            _ minutes: Int,
            _ hours: Int
        ) -> [String: Any] {

            [
                "usedPercent": percent,
                "windowDurationMins": minutes,
                "resetsAt": Int(
                    now.timeIntervalSince1970
                ) + hours * 3600
            ]
        }

        let data: [String: Any] = [

            "updatedAt": timestamp,
            "provider": "OpenAI",
            "plan": "Demo",
            "lifetimeTokens": 2_500_000_000,
            "peakDailyTokens": 125_000_000,
            "currentStreakDays": 5,
            "longestStreakDays": 24,
            "longestRunningTurnSec": 420,
            "availableResets": 3,

            "primaryLimit": limit(24, 300, 3),
            "secondaryLimit": limit(76, 10080, 65),

            "dailyUsage": history(seed: 17),

            "claude": [

                "provider": "Claude Code",
                "lifetimeTokens": 1_800_000_000,
                "peakDailyTokens": 98_000_000,
                "currentStreakDays": 5,
                "longestStreakDays": 24,
                "limitsUpdatedAt": timestamp,

                "primaryLimit": limit(18, 300, 4),
                "secondaryLimit": limit(42, 10080, 96),

                "dailyUsage": history(seed: 23)

            ] as [String: Any]
        ]

        do {

            let json = try JSONSerialization.data(
                withJSONObject: data
            )

            return try JSONDecoder().decode(
                UsageData.self,
                from: json
            )

        } catch {

            print("Demo data error:", error)
            return nil
        }
    }
}
