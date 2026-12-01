import SwiftUI
import Charts

struct AnalyticsView: View {

    let usage: UsageData

    @State private var range = "30D"
    @State private var provider = "Both"
    @State private var selectedDate: Date?

    private let ranges = ["7D", "30D", "90D", "All"]
    private let providers = ["Both", "OpenAI", "Claude"]

    private struct Activity: Identifiable {

        let date: Date
        let openAI: Int64
        let claude: Int64

        var id: Date { date }

        var total: Int64 {
            openAI + claude
        }
    }

    private var activities: [Activity] {

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        var openAI: [Date: Int64] = [:]
        var claude: [Date: Int64] = [:]

        for day in usage.dailyUsage {

            if let date = formatter.date(from: day.startDate) {
                openAI[date, default: 0] += day.tokens
            }
        }

        for day in usage.claude?.dailyUsage ?? [] {

            if let date = formatter.date(from: day.startDate) {
                claude[date, default: 0] += day.tokens
            }
        }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let days: Int

        switch range {
        case "7D":
            days = 7
        case "90D":
            days = 90
        case "All":
            let earliest = (
                Array(openAI.keys) +
                Array(claude.keys)
            ).min() ?? today

            days = max(
                1,
                (calendar.dateComponents(
                    [.day],
                    from: earliest,
                    to: today
                ).day ?? 0) + 1
            )
        default:
            days = 30
        }

        return (0..<days).reversed().compactMap { offset in

            guard let date = calendar.date(
                byAdding: .day,
                value: -offset,
                to: today
            ) else { return nil }

            return Activity(
                date: date,
                openAI: openAI[date] ?? 0,
                claude: claude[date] ?? 0
            )
        }
    }

    private var openAITotal: Int64 {
        activities.reduce(0) { $0 + $1.openAI }
    }

    private var claudeTotal: Int64 {
        activities.reduce(0) { $0 + $1.claude }
    }

    private var selectedTotal: Int64 {

        switch provider {
        case "OpenAI":
            return openAITotal
        case "Claude":
            return claudeTotal
        default:
            return openAITotal + claudeTotal
        }
    }

    private func selectedTokens(
        _ activity: Activity
    ) -> Int64 {

        switch provider {
        case "OpenAI":
            return activity.openAI
        case "Claude":
            return activity.claude
        default:
            return activity.total
        }
    }

    var body: some View {

        VStack(alignment: .leading, spacing: 20) {

            Picker("Time Range", selection: $range) {

                ForEach(ranges, id: \.self) { item in
                    Text(item).tag(item)
                }
            }
            .pickerStyle(.segmented)

            Picker("Provider", selection: $provider) {

                ForEach(providers, id: \.self) { item in
                    Text(item).tag(item)
                }
            }
            .pickerStyle(.segmented)

            dailyChart

            breakdownCard

            insightsCard

            recordsCard
        }
        .animation(.easeInOut(duration: 0.2), value: range)
        .animation(.easeInOut(duration: 0.2), value: provider)
    }

    // MARK: - Daily Activity

    private var selectedActivity: Activity? {

        guard let selectedDate else { return nil }

        return activities.min { first, second in

            abs(first.date.timeIntervalSince(selectedDate)) <
            abs(second.date.timeIntervalSince(selectedDate))
        }
    }

    private var dailyChart: some View {

        VStack(alignment: .leading, spacing: 14) {

            HStack {

                Label(
                    "Daily Usage",
                    systemImage: "chart.xyaxis.line"
                )
                .font(.headline)

                Spacer()

                if selectedDate != nil {

                    Button {
                        selectedDate = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear chart selection")
                }
            }

            Text(
                selectedActivity.map {
                    selectedTokens($0).formatted()
                } ?? UsageData.formatTokens(selectedTotal)
            )
            .font(.system(
                size: 36,
                weight: .bold,
                design: .rounded
            ))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .monospacedDigit()

            if let selected = selectedActivity {

                Text(
                    selected.date.formatted(
                        date: .complete,
                        time: .omitted
                    )
                )
                .font(.caption)
                .foregroundStyle(TokenHoundTheme.accent)

            } else {

                Text("Recorded tokens in selected period")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Chart {

                ForEach(activities) { day in

                    if provider != "Claude" {

                        LineMark(
                            x: .value("Date", day.date),
                            y: .value(
                                "Tokens",
                                Double(day.openAI) / 1_000_000
                            ),
                            series: .value("Provider", "OpenAI")
                        )
                        .foregroundStyle(TokenHoundTheme.silver)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }

                    if provider != "OpenAI" {

                        LineMark(
                            x: .value("Date", day.date),
                            y: .value(
                                "Tokens",
                                Double(day.claude) / 1_000_000
                            ),
                            series: .value("Provider", "Claude")
                        )
                        .foregroundStyle(TokenHoundTheme.accent)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                }

                if let selected = selectedActivity {

                    RuleMark(
                        x: .value("Selected date", selected.date)
                    )
                    .foregroundStyle(.gray)
                    .lineStyle(
                        StrokeStyle(
                            lineWidth: 1,
                            dash: [4, 4]
                        )
                    )

                    if provider != "Claude" {

                        PointMark(
                            x: .value("Date", selected.date),
                            y: .value(
                                "Tokens",
                                Double(selected.openAI) / 1_000_000
                            )
                        )
                        .foregroundStyle(TokenHoundTheme.silver)
                        .symbolSize(65)
                    }

                    if provider != "OpenAI" {

                        PointMark(
                            x: .value("Date", selected.date),
                            y: .value(
                                "Tokens",
                                Double(selected.claude) / 1_000_000
                            )
                        )
                        .foregroundStyle(TokenHoundTheme.accent)
                        .symbolSize(65)
                    }
                }
            }
            .chartXSelection(value: $selectedDate)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .chartXAxis {

                AxisMarks(
                    values: .automatic(desiredCount: 3)
                ) {
                    AxisGridLine()
                    AxisValueLabel(
                        format: .dateTime.month().day()
                    )
                }
            }
            .chartYScale(
                domain: .automatic(includesZero: true)
            )
            .frame(height: 220)
            .onChange(of: range) {
                selectedDate = nil
            }
            .onChange(of: provider) {
                selectedDate = nil
            }

            if let selected = selectedActivity {

                Divider()

                HStack(spacing: 16) {

                    if provider != "Claude" {

                        VStack(alignment: .leading, spacing: 5) {

                            Label(
                                "OpenAI",
                                systemImage: "circle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(TokenHoundTheme.silver)

                            Text(selected.openAI.formatted())
                                .font(.headline)
                                .monospacedDigit()
                                .minimumScaleFactor(0.5)
                        }
                    }

                    Spacer(minLength: 0)

                    if provider != "OpenAI" {

                        VStack(alignment: .trailing, spacing: 5) {

                            Label(
                                "Claude",
                                systemImage: "circle.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(TokenHoundTheme.accent)

                            Text(selected.claude.formatted())
                                .font(.headline)
                                .monospacedDigit()
                                .minimumScaleFactor(0.5)
                        }
                    }
                }

            } else {

                HStack(spacing: 18) {

                    if provider != "Claude" {

                        Label(
                            "OpenAI",
                            systemImage: "circle.fill"
                        )
                        .foregroundStyle(TokenHoundTheme.silver)
                    }

                    if provider != "OpenAI" {

                        Label(
                            "Claude",
                            systemImage: "circle.fill"
                        )
                        .foregroundStyle(TokenHoundTheme.accent)
                    }
                }
                .font(.caption)

                Label(
                    "Touch and drag to explore daily usage",
                    systemImage: "hand.point.up.left"
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
            }

            Text(
                "Chart values in millions of recorded tokens. " +
                "Zero may indicate no available record."
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .houndCard()
    }
    // MARK: - Provider Breakdown

    private var breakdownCard: some View {

        let total = openAITotal + claudeTotal

        let openAIShare = total > 0
            ? Double(openAITotal) / Double(total)
            : 0

        let claudeShare = total > 0
            ? Double(claudeTotal) / Double(total)
            : 0

        return VStack(alignment: .leading, spacing: 18) {

            Label(
                "Usage Breakdown",
                systemImage: "chart.pie.fill"
            )
            .font(.headline)

            HStack(spacing: 20) {

                ZStack {

                    Circle()
                        .stroke(
                            Color.white.opacity(0.08),
                            lineWidth: 16
                        )

                    Circle()
                        .trim(from: 0, to: openAIShare)
                        .stroke(
                            TokenHoundTheme.silver,
                            lineWidth: 16
                        )
                        .rotationEffect(.degrees(-90))

                    Circle()
                        .trim(
                            from: openAIShare,
                            to: openAIShare + claudeShare
                        )
                        .stroke(
                            TokenHoundTheme.accent,
                            lineWidth: 16
                        )
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 3) {

                        Text(UsageData.formatTokens(total))
                            .font(.title3.bold())
                            .minimumScaleFactor(0.5)

                        Text("Tokens")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(20)
                }
                .frame(width: 130, height: 130)
                .padding(8)

                VStack(alignment: .leading, spacing: 18) {

                    breakdownRow(
                        "OpenAI",
                        tokens: openAITotal,
                        share: openAIShare,
                        color: TokenHoundTheme.silver
                    )

                    breakdownRow(
                        "Claude",
                        tokens: claudeTotal,
                        share: claudeShare,
                        color: TokenHoundTheme.accent
                    )
                }

                Spacer(minLength: 0)
            }

            Text("Both providers · selected date range")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .houndCard()
    }

    private func breakdownRow(
        _ name: String,
        tokens: Int64,
        share: Double,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 4) {

            Label(name, systemImage: "circle.fill")
                .font(.caption)
                .foregroundStyle(color)

            Text(UsageData.formatTokens(tokens))
                .font(.headline)

            Text(String(format: "%.1f%% of total", share * 100))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Insights

    private var insightsCard: some View {

        let data = activities

        let activeDays = data.filter {
            selectedTokens($0) > 0
        }.count

        let average = data.isEmpty
            ? 0
            : selectedTotal / Int64(data.count)

        let peak = data.map {
            selectedTokens($0)
        }.max() ?? 0

        return VStack(alignment: .leading, spacing: 16) {

            Label(
                "Period Insights",
                systemImage: "chart.bar.xaxis"
            )
            .font(.headline)

            insightRow(
                "Daily average",
                value: UsageData.formatTokens(average),
                icon: "calendar"
            )

            Divider()

            insightRow(
                "Peak usage day",
                value: UsageData.formatTokens(peak),
                icon: "arrow.up.right"
            )

            Divider()

            insightRow(
                "Recorded active days",
                value: "\(activeDays) of \(data.count)",
                icon: "flame"
            )
        }
        .houndCard()
    }

    // MARK: - Personal Records

    private var recordsCard: some View {

        VStack(alignment: .leading, spacing: 16) {

            Label(
                "Personal Records",
                systemImage: "trophy"
            )
            .font(.headline)

            insightRow(
                "OpenAI peak day",
                value: UsageData.formatTokens(
                    usage.peakDailyTokens
                ),
                icon: "sparkles"
            )

            insightRow(
                "OpenAI longest streak",
                value: "\(usage.longestStreakDays)d",
                icon: "flame"
            )

            if let claude = usage.claude {

                Divider()

                insightRow(
                    "Claude peak day",
                    value: UsageData.formatTokens(
                        claude.peakDailyTokens
                    ),
                    icon: "asterisk"
                )

                insightRow(
                    "Claude longest streak",
                    value: "\(claude.longestStreakDays)d",
                    icon: "flame"
                )
            }

            Text("Records reflect available history.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .houndCard()
    }

    private func insightRow(
        _ title: String,
        value: String,
        icon: String
    ) -> some View {

        HStack {

            Image(systemName: icon)
                .foregroundStyle(TokenHoundTheme.accent)
                .frame(width: 24)

            Text(title)
                .font(.subheadline)

            Spacer()

            Text(value)
                .font(.subheadline.bold())
                .monospacedDigit()
        }
    }
}
