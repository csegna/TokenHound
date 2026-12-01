import WidgetKit
import SwiftUI
import Foundation
import AppIntents

// MARK: - Timeline Entry

struct UsageEntry: TimelineEntry {
    let date: Date
    let usage: UsageData?
}

// MARK: - Data Provider

struct Provider: TimelineProvider {

    private var cacheURL: URL {
        FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent("cached-usage.json")
    }

    func placeholder(in context: Context) -> UsageEntry {
        loadCachedEntry()
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (UsageEntry) -> Void
    ) {
        completion(loadCachedEntry())
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<UsageEntry>) -> Void
    ) {
        Task {
            let entry = await fetchLatestEntry()

            completion(
                Timeline(
                    entries: [entry],
                    policy: .after(
                        Date().addingTimeInterval(900)
                    )
                )
            )
        }
    }

    private func fetchLatestEntry() async -> UsageEntry {

        if DemoUsage.enabled {
            return UsageEntry(
                date: Date(),
                usage: DemoUsage.snapshot()
            )
        }

        guard let key = SecureStorage.load() else {
            return loadCachedEntry()
        }

        do {
            let usage = try await UsageClient.fetch(
                accessKey: key
            )

            if let encoded = try? JSONEncoder().encode(usage) {
                try? FileManager.default.createDirectory(
                    at: cacheURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )

                try? encoded.write(
                    to: cacheURL,
                    options: .atomic
                )
            }

            return UsageEntry(date: Date(), usage: usage)

        } catch {
            return loadCachedEntry()
        }
    }

    private func loadCachedEntry() -> UsageEntry {

        if DemoUsage.enabled {
            return UsageEntry(
                date: Date(),
                usage: DemoUsage.snapshot()
            )
        }

        if let data = try? Data(contentsOf: cacheURL),
           let usage = try? UsageData.decode(data) {
            return UsageEntry(date: Date(), usage: usage)
        }

        if let url = Bundle.main.url(
            forResource: "usage",
            withExtension: "json"
        ),
           let data = try? Data(contentsOf: url),
           let usage = try? UsageData.decode(data) {
            return UsageEntry(date: Date(), usage: usage)
        }

        return UsageEntry(date: Date(), usage: nil)
    }
}

// MARK: - Widget Interface

enum HoundWidgetMode {
    case combined
    case openAI
    case claude
    case limits
}

struct UsageWidgetExtensionEntryView: View {

    let entry: UsageEntry
    var mode: HoundWidgetMode = .combined

    @Environment(\.widgetFamily) private var family

    private let silver = Color(
        red: 0.82, green: 0.84, blue: 0.87
    )

    private let orange = Color(
        red: 1, green: 0.46, blue: 0.15
    )

    var body: some View {

        VStack(alignment: .leading, spacing: 7) {

            header

            if let usage = entry.usage {

                switch mode {

                case .combined:

                    if family == .systemSmall {
                        compactCombined(usage)
                    } else {
                        combined(usage)
                    }

                case .openAI:

                    openAIColumn(usage)

                case .claude:

                    claudeColumn(usage)

                case .limits:

                    limitsMonitor(usage)
                }

            } else {

                Spacer()

                Text("No usage data")
                    .font(.headline)

                Text("Connect to your Mac")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Spacer()
            }
        }
        .foregroundStyle(.white)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(white: 0.10),
                    Color.black
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .environment(\.colorScheme, .dark)
    }

    // MARK: - Header

    private var header: some View {

        HStack(spacing: 4) {

            switch mode {

            case .combined:

                HStack(spacing: 0) {
                    Text("Token")
                        .foregroundStyle(.white)

                    Text(DemoUsage.enabled ? "Hound Demo" : "Hound")
                        .foregroundStyle(orange)
                }

            case .openAI:

                Label(DemoUsage.enabled ? "OpenAI Demo" : "OpenAI", systemImage: "sparkles")
                    .foregroundStyle(silver)

            case .claude:

                Label(DemoUsage.enabled ? "Claude Demo" : "Claude", systemImage: "asterisk")
                    .foregroundStyle(orange)

            case .limits:

                Label(DemoUsage.enabled ? "Demo Limits" : "Usage Limits", systemImage: "gauge")
            }

            Spacer(minLength: 2)

            Button(intent: RefreshUsageIntent()) {

                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(orange)
                    .frame(width: 24, height: 24)
                    .background(
                        Color.white.opacity(0.08),
                        in: Circle()
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Refresh usage")
        }
        .font(.system(size: 13, weight: .bold))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    // MARK: - Combined Widget

    private func combined(_ usage: UsageData) -> some View {

        HStack(alignment: .top, spacing: 12) {

            openAIColumn(usage, showName: true)

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(width: 1)

            claudeColumn(usage, showName: true)
        }
    }

    private func compactCombined(
        _ usage: UsageData
    ) -> some View {

        VStack(alignment: .leading, spacing: 8) {

            Text(UsageData.formatTokens(usage.combinedTokens))
                .font(.system(
                    size: 30,
                    weight: .bold,
                    design: .rounded
                ))
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text("Total recorded tokens")
                .font(.system(size: 9))
                .foregroundStyle(.secondary)

            HStack {

                VStack(alignment: .leading, spacing: 2) {

                    Text("OpenAI")
                        .foregroundStyle(silver)

                    Text(
                        UsageData.formatTokens(
                            usage.lifetimeTokens
                        )
                    )
                    .fontWeight(.bold)
                }

                Spacer(minLength: 2)

                VStack(alignment: .trailing, spacing: 2) {

                    Text("Claude")
                        .foregroundStyle(orange)

                    Text(
                        usage.claude.map {
                            UsageData.formatTokens(
                                $0.lifetimeTokens
                            )
                        } ?? "—"
                    )
                    .fontWeight(.bold)
                }
            }
            .font(.system(size: 12))
            .minimumScaleFactor(0.5)
            .lineLimit(1)

            Spacer(minLength: 0)

            freshness(usage.updatedAt, label: "Snapshot")
        }
    }

    // MARK: - Provider Widgets

    private func openAIColumn(
        _ usage: UsageData,
        showName: Bool = false
    ) -> some View {

        providerColumn(
            name: "OpenAI",
            icon: "sparkles",
            tokens: usage.lifetimeTokens,
            peak: usage.peakDailyTokens,
            streak: usage.currentStreakDays,
            primary: usage.primaryLimit,
            secondary: usage.secondaryLimit,
            timestamp: usage.updatedAt,
            color: silver,
            showName: showName
        )
    }

    private func claudeColumn(
        _ usage: UsageData,
        showName: Bool = false
    ) -> some View {

        providerColumn(
            name: "Claude",
            icon: "asterisk",
            tokens: usage.claude?.lifetimeTokens,
            peak: usage.claude?.peakDailyTokens,
            streak: usage.claude?.currentStreakDays,
            primary: usage.claude?.primaryLimit,
            secondary: usage.claude?.secondaryLimit,
            timestamp: usage.claude?.limitsUpdatedAt,
            color: orange,
            showName: showName
        )
    }

    private func providerColumn(
        name: String,
        icon: String,
        tokens: Int64?,
        peak: Int64?,
        streak: Int?,
        primary: UsageLimit?,
        secondary: UsageLimit?,
        timestamp: String?,
        color: Color,
        showName: Bool
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            if showName {

                Label(name, systemImage: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color)
            }

            Text(
                tokens.map {
                    UsageData.formatTokens($0)
                } ?? "—"
            )
            .font(.system(
                size: 26,
                weight: .bold,
                design: .rounded
            ))
            .foregroundStyle(color)
            .minimumScaleFactor(0.5)
            .lineLimit(1)

            HStack(spacing: 3) {

                Text(
                    "Peak " + (
                        peak.map {
                            UsageData.formatTokens($0)
                        } ?? "—"
                    )
                )

                Spacer(minLength: 0)

                Image(systemName: "flame")

                Text(streak.map { "\($0)d" } ?? "—")
            }
            .font(.system(size: 9))
            .foregroundStyle(.secondary)
            .minimumScaleFactor(0.6)
            .lineLimit(1)

            usageBar("5-hour", limit: primary, color: color)

            usageBar("Weekly", limit: secondary, color: color)

            Spacer(minLength: 0)

            freshness(timestamp, label: "Limits")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Usage Bars

    private func validPercent(
        _ limit: UsageLimit?
    ) -> Double? {

        guard let limit,
              limit.resetDate > entry.date
        else { return nil }

        return min(100, max(0, limit.usedPercent))
    }

    private func usageBar(
        _ name: String,
        limit: UsageLimit?,
        color: Color
    ) -> some View {

        let percent = validPercent(limit)

        return VStack(alignment: .leading, spacing: 3) {

            HStack(spacing: 2) {

                Text(name)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 0)

                Text(percent.map { "\(Int($0))%" } ?? "—")
                    .fontWeight(.semibold)
            }
            .font(.system(size: 10))
            .lineLimit(1)

            GeometryReader { geometry in

                ZStack(alignment: .leading) {

                    Capsule()
                        .fill(Color.white.opacity(0.12))

                    Capsule()
                        .fill(
                            (percent ?? 0) >= 95
                            ? Color.red : color
                        )
                        .frame(
                            width: geometry.size.width *
                            (percent ?? 0) / 100
                        )
                }
            }
            .frame(height: 4)
        }
    }

    // MARK: - Limits Monitor

    private func limitsMonitor(
        _ usage: UsageData
    ) -> some View {

        VStack(spacing: 7) {

            HStack(spacing: 7) {

                limitRing(
                    provider: "OpenAI",
                    name: "5-hour",
                    limit: usage.primaryLimit,
                    color: silver
                )

                limitRing(
                    provider: "OpenAI",
                    name: "Weekly",
                    limit: usage.secondaryLimit,
                    color: silver
                )

                limitRing(
                    provider: "Claude",
                    name: "5-hour",
                    limit: usage.claude?.primaryLimit,
                    color: orange
                )

                limitRing(
                    provider: "Claude",
                    name: "Weekly",
                    limit: usage.claude?.secondaryLimit,
                    color: orange
                )
            }

            Spacer(minLength: 0)

            HStack {

                freshness(
                    usage.updatedAt,
                    label: "OpenAI"
                )

                Spacer(minLength: 2)

                freshness(
                    usage.claude?.limitsUpdatedAt,
                    label: "Claude"
                )
            }
        }
    }

    private func limitRing(
        provider: String,
        name: String,
        limit: UsageLimit?,
        color: Color
    ) -> some View {

        let percent = validPercent(limit)

        return VStack(spacing: 4) {

            ZStack {

                Circle()
                    .stroke(
                        Color.white.opacity(0.12),
                        lineWidth: 5
                    )

                Circle()
                    .trim(
                        from: 0,
                        to: (percent ?? 0) / 100
                    )
                    .stroke(
                        (percent ?? 0) >= 95
                        ? Color.red : color,
                        style: StrokeStyle(
                            lineWidth: 5,
                            lineCap: .round
                        )
                    )
                    .rotationEffect(.degrees(-90))

                Text(percent.map { "\(Int($0))%" } ?? "—")
                    .font(.system(
                        size: 16,
                        weight: .bold,
                        design: .rounded
                    ))
                    .foregroundStyle(color)
                    .minimumScaleFactor(0.5)
            }
            .frame(maxWidth: 52, maxHeight: 52)
            .aspectRatio(1, contentMode: .fit)

            Text(provider)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)

            Text(name)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Data Freshness

    private func freshness(
        _ timestamp: String?,
        label: String
    ) -> some View {

        let date = parseDate(timestamp)

        let age = date.map {
            max(0, entry.date.timeIntervalSince($0))
        } ?? .infinity

        let color: Color =
            age <= 1800 ? .green :
            age <= 7200 ? .orange : .gray

        return HStack(spacing: 3) {

            Circle()
                .fill(color)
                .frame(width: 5, height: 5)

            Text(label)

            if let date {
                Text(date, style: .relative)
            } else {
                Text("Unavailable")
            }
        }
        .font(.system(size: 8))
        .foregroundStyle(.secondary)
        .minimumScaleFactor(0.6)
        .lineLimit(1)
    }

    private func parseDate(
        _ timestamp: String?
    ) -> Date? {

        guard let timestamp else { return nil }

        let formatter = ISO8601DateFormatter()

        formatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]

        if let date = formatter.date(from: timestamp) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime]

        return formatter.date(from: timestamp)
    }
}

// MARK: - Widget Configurations

struct UsageWidgetExtension: Widget {

    var mode: HoundWidgetMode = .combined

    private var kind: String {

        switch mode {
        case .combined:
            return "UsageWidgetExtension"
        case .openAI:
            return "TokenHoundOpenAI"
        case .claude:
            return "TokenHoundClaude"
        case .limits:
            return "TokenHoundLimits"
        }
    }

    private var name: String {

        switch mode {
        case .combined:
            return "TokenHound"
        case .openAI:
            return "OpenAI Usage"
        case .claude:
            return "Claude Usage"
        case .limits:
            return "Usage Limits"
        }
    }

    private var families: [WidgetFamily] {

        switch mode {
        case .combined:
            return [.systemSmall, .systemMedium]
        case .openAI, .claude:
            return [.systemSmall]
        case .limits:
            return [.systemMedium]
        }
    }

    var body: some WidgetConfiguration {

        StaticConfiguration(
            kind: kind,
            provider: Provider()
        ) { entry in

            UsageWidgetExtensionEntryView(
                entry: entry,
                mode: mode
            )
        }
        .configurationDisplayName(name)
        .description(
            "Private AI usage analytics with interactive refresh."
        )
        .supportedFamilies(families)
    }
}
