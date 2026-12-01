import SwiftUI
import Charts

struct ClaudeDashboard: View {

    let usage: ClaudeUsage

    private let accent = Color(
        red: 0.85,
        green: 0.47,
        blue: 0.34
    )

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack {
                Image(systemName: "asterisk")
                    .foregroundStyle(accent)

                Text("Claude Code")
                    .font(.title2.bold())

                Spacer()
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ],
                spacing: 10
            ) {
                metric(
                    "Recorded tokens",
                    UsageData.formatTokens(
                        usage.lifetimeTokens
                    )
                )

                metric(
                    "Peak day",
                    UsageData.formatTokens(
                        usage.peakDailyTokens
                    )
                )

                metric(
                    "Current streak",
                    "\(usage.currentStreakDays)d"
                )

                metric(
                    "Longest streak",
                    "\(usage.longestStreakDays)d"
                )
            }

            Divider()

            Text("Claude Token History")
                .font(.headline)

            Chart(usage.dailyUsage, id: \.startDate) { day in
                BarMark(
                    x: .value("Date", day.startDate),
                    y: .value(
                        "Tokens (M)",
                        Double(day.tokens) / 1_000_000
                    )
                )
                .foregroundStyle(accent.gradient)
                .cornerRadius(3)
            }
            .chartXAxis(.hidden)
            .frame(height: 140)

            HStack {
                Text(usage.dailyUsage.first?.startDate ?? "")
                Spacer()
                Text(usage.dailyUsage.last?.startDate ?? "")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)

            Label(
                "Recorded local Claude Code history",
                systemImage: "lock.shield"
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            Divider()

            Text("Subscription Usage")
                .font(.headline)

            subscriptionLimit(
                "Five-hour limit",
                limit: usage.primaryLimit
            )

            subscriptionLimit(
                "Weekly limit",
                limit: usage.secondaryLimit
            )

            if let updated = usage.limitsUpdatedAt {
                Text("Limits collected: \(updated)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(
            RoundedRectangle(cornerRadius: 18)
        )
    }
    private func subscriptionLimit(
        _ title: String,
        limit: UsageLimit?
    ) -> some View {

        VStack(alignment: .leading, spacing: 6) {

            HStack {
                Text(title)
                    .font(.subheadline)

                Spacer()

                Text(limit.map {
                    "\(Int($0.usedPercent))%"
                } ?? "—")
                .font(.headline)
            }

            ProgressView(
                value: min(
                    100,
                    max(0, limit?.usedPercent ?? 0)
                ),
                total: 100
            )
            .tint(accent)

            if let limit {
                if limit.resetDate > Date() {
                    HStack {
                        Text("Resets in")
                        Text(limit.resetDate, style: .relative)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                } else {
                    Text("Awaiting updated usage")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
    }
    private func metric(
        _ title: String,
        _ value: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 6) {

            Text(value)
                .font(.system(size: 27, weight: .bold))
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(12)
        .background(
            accent.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 12)
        )
    }
}
