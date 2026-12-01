import SwiftUI
import Charts

struct OverviewView: View {

    let usage: UsageData

    private var total: Int64 {
        usage.lifetimeTokens +
        (usage.claude?.lifetimeTokens ?? 0)
    }

    private var openAIShare: Double {
        guard total > 0 else { return 0 }

        return Double(usage.lifetimeTokens) / Double(total)
    }

    var body: some View {

        VStack(alignment: .leading, spacing: 20) {

            combinedCard

            Text("Subscription Usage")
                .font(.title3.bold())

            providerCard(
                name: "OpenAI",
                icon: "sparkles",
                tokens: usage.lifetimeTokens,
                peak: usage.peakDailyTokens,
                streak: usage.currentStreakDays,
                primary: usage.primaryLimit,
                secondary: usage.secondaryLimit,
                updated: usage.updatedAt,
                color: TokenHoundTheme.silver
            )

            if let claude = usage.claude {

                providerCard(
                    name: "Claude Code",
                    icon: "asterisk",
                    tokens: claude.lifetimeTokens,
                    peak: claude.peakDailyTokens,
                    streak: claude.currentStreakDays,
                    primary: claude.primaryLimit,
                    secondary: claude.secondaryLimit,
                    updated: claude.limitsUpdatedAt,
                    color: TokenHoundTheme.accent
                )
            }

            activityCard
        }
    }

    private var combinedCard: some View {

        VStack(alignment: .leading, spacing: 14) {

            Label(
                "Total Recorded AI Usage",
                systemImage: "square.stack.3d.up"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)

            Text(UsageData.formatTokens(total))
                .font(.system(
                    size: 54,
                    weight: .bold,
                    design: .rounded
                ))
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text("Tokens across connected providers")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            GeometryReader { geometry in

                HStack(spacing: 0) {

                    Rectangle()
                        .fill(TokenHoundTheme.silver)
                        .frame(
                            width: geometry.size.width *
                            openAIShare
                        )

                    Rectangle()
                        .fill(TokenHoundTheme.accent)
                }
            }
            .frame(height: 12)
            .clipShape(Capsule())

            HStack {

                VStack(alignment: .leading, spacing: 5) {

                    Label("OpenAI", systemImage: "sparkles")
                        .font(.caption)

                    Text(
                        String(
                            format: "%.1f%%",
                            openAIShare * 100
                        )
                    )
                    .font(.headline)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 5) {

                    Label("Claude", systemImage: "asterisk")
                        .font(.caption)
                        .foregroundStyle(TokenHoundTheme.accent)

                    Text(
                        String(
                            format: "%.1f%%",
                            total > 0
                                ? (1 - openAIShare) * 100
                                : 0
                        )
                    )
                    .font(.headline)
                }
            }

            Text("Providers may count tokens differently.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .houndCard()
    }

    private func providerCard(
        name: String,
        icon: String,
        tokens: Int64,
        peak: Int64,
        streak: Int,
        primary: UsageLimit?,
        secondary: UsageLimit?,
        updated: String?,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 16) {

            HStack {

                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)

                Text(name)
                    .font(.headline)

                Spacer()

                Text(UsageData.formatTokens(tokens))
                    .font(.title3.bold())
            }

            Divider()

            HStack(spacing: 16) {

                HoundLimit(
                    title: "5-hour limit",
                    limit: primary,
                    color: color
                )

                Divider()

                HoundLimit(
                    title: "Weekly limit",
                    limit: secondary,
                    color: color
                )
            }

            Divider()

            HStack {

                VStack(alignment: .leading, spacing: 4) {

                    Text("Peak day")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(UsageData.formatTokens(peak))
                        .font(.headline)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {

                    Text("Current streak")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Label(
                        "\(streak)d",
                        systemImage: "flame"
                    )
                    .font(.headline)
                }
            }

            HoundFreshness(timestamp: updated)
        }
        .houndCard()
    }

    private var activityCard: some View {

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        let _ = {
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
        }()

        let dates = (0..<30).reversed().compactMap {
            calendar.date(
                byAdding: .day,
                value: -$0,
                to: today
            )
        }

        return VStack(alignment: .leading, spacing: 14) {

            HStack {

                Text("Usage Activity")
                    .font(.headline)

                Spacer()

                Text("30 days")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Chart {

                ForEach(dates, id: \.self) { date in

                    let key = formatter.string(from: date)

                    let openAI = usage.dailyUsage
                        .first { $0.startDate == key }?.tokens ?? 0

                    let claude = usage.claude?.dailyUsage
                        .first { $0.startDate == key }?.tokens ?? 0

                    BarMark(
                        x: .value("Date", date, unit: .day),
                        y: .value(
                            "Tokens",
                            Double(openAI) / 1_000_000
                        )
                    )
                    .foregroundStyle(TokenHoundTheme.silver)

                    BarMark(
                        x: .value("Date", date, unit: .day),
                        y: .value(
                            "Tokens",
                            Double(claude) / 1_000_000
                        )
                    )
                    .foregroundStyle(TokenHoundTheme.accent)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 160)

            HStack(spacing: 16) {

                Label("OpenAI", systemImage: "circle.fill")
                    .foregroundStyle(TokenHoundTheme.silver)

                Label("Claude", systemImage: "circle.fill")
                    .foregroundStyle(TokenHoundTheme.accent)
            }
            .font(.caption2)

            Text("Millions of recorded tokens")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .houndCard()
    }
}
