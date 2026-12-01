import SwiftUI

struct LimitsView: View {

    let usage: UsageData

    var body: some View {

        VStack(alignment: .leading, spacing: 20) {

            providerLimits(
                name: "OpenAI",
                subtitle: usage.plan?.capitalized ?? "Subscription",
                icon: "sparkles",
                primary: usage.primaryLimit,
                secondary: usage.secondaryLimit,
                updated: usage.updatedAt,
                color: TokenHoundTheme.silver
            )

            if let claude = usage.claude {

                providerLimits(
                    name: "Claude Code",
                    subtitle: "Subscription usage",
                    icon: "asterisk",
                    primary: claude.primaryLimit,
                    secondary: claude.secondaryLimit,
                    updated: claude.limitsUpdatedAt,
                    color: TokenHoundTheme.accent
                )
            }

            resetsCard

            informationCard
        }
    }

    private func providerLimits(
        name: String,
        subtitle: String,
        icon: String,
        primary: UsageLimit?,
        secondary: UsageLimit?,
        updated: String?,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 20) {

            HStack(spacing: 12) {

                Image(systemName: icon)
                    .font(.system(size: 25))
                    .foregroundStyle(color)
                    .frame(width: 46, height: 46)
                    .background(
                        color.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 14)
                    )

                VStack(alignment: .leading, spacing: 4) {

                    Text(name)
                        .font(.title3.bold())

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            HoundFreshness(timestamp: updated)

            Divider()

            detailedLimit(
                title: "Five-hour allowance",
                limit: primary,
                color: color
            )

            Divider()

            detailedLimit(
                title: "Weekly allowance",
                limit: secondary,
                color: color
            )
        }
        .houndCard()
    }

    private func detailedLimit(
        title: String,
        limit: UsageLimit?,
        color: Color
    ) -> some View {

        TimelineView(.periodic(from: .now, by: 1)) { context in

            VStack(alignment: .leading, spacing: 12) {

                Text(title)
                    .font(.subheadline.weight(.medium))

                if let limit, limit.resetDate > context.date {

                    let progress = min(
                        100,
                        max(0, limit.usedPercent)
                    )

                    let remaining = max(
                        0,
                        100 - progress
                    )

                    let progressColor =
                        progress >= 95
                        ? Color.red
                        : progress >= 80
                        ? TokenHoundTheme.accent
                        : color

                    HStack(alignment: .firstTextBaseline) {

                        Text("\(Int(progress))%")
                            .font(.system(
                                size: 42,
                                weight: .bold,
                                design: .rounded
                            ))
                            .foregroundStyle(progressColor)

                        Text("used")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Spacer()

                        Text("\(Int(remaining))% left")
                            .font(.subheadline.bold())
                    }

                    GeometryReader { geometry in

                        ZStack(alignment: .leading) {

                            Capsule()
                                .fill(Color.white.opacity(0.10))

                            Capsule()
                                .fill(progressColor.gradient)
                                .frame(
                                    width: geometry.size.width *
                                    progress / 100
                                )
                        }
                    }
                    .frame(height: 10)

                    HStack {

                        Label(
                            "Resets in",
                            systemImage: "clock"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Spacer()

                        Text(
                            resetCountdown(
                                limit.resetDate,
                                now: context.date
                            )
                        )
                            .font(.system(
                                .subheadline,
                                design: .monospaced
                            ))
                            .foregroundStyle(color)
                    }

                    HStack {

                        Text("Reset date")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Spacer()

                        Text(
                            limit.resetDate.formatted(
                                date: .abbreviated,
                                time: .shortened
                            )
                        )
                        .font(.caption)
                    }

                } else {

                    Label(
                        "Awaiting fresh usage data",
                        systemImage: "clock.arrow.circlepath"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
        }
    }
    private func resetCountdown(
        _ date: Date,
        now: Date
    ) -> String {

        let seconds = max(
            0,
            Int(date.timeIntervalSince(now))
        )

        let days = seconds / 86400
        let hours = (seconds % 86400) / 3600
        let minutes = (seconds % 3600) / 60
        let remaining = seconds % 60

        if days > 0 {
            return "\(days)d \(hours)h \(minutes)m"
        }

        if hours > 0 {
            return "\(hours)h \(minutes)m \(remaining)s"
        }

        return "\(minutes)m \(remaining)s"
    }
    
    private var resetsCard: some View {

        HStack(spacing: 16) {

            Image(systemName: "arrow.clockwise")
                .font(.title2)
                .foregroundStyle(TokenHoundTheme.accent)
                .frame(width: 44, height: 44)
                .background(
                    TokenHoundTheme.accent.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 14)
                )

            VStack(alignment: .leading, spacing: 4) {

                Text("Available Codex Resets")
                    .font(.headline)

                Text("Reported account allowance")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(
                usage.availableResets.map {
                    String($0)
                } ?? "—"
            )
            .font(.system(
                size: 32,
                weight: .bold,
                design: .rounded
            ))
        }
        .houndCard()
    }

    private var informationCard: some View {

        VStack(alignment: .leading, spacing: 12) {

            Label(
                "About Usage Limits",
                systemImage: "info.circle"
            )
            .font(.headline)

            Text(
                "Usage percentages are reported by each " +
                "provider and do not necessarily correspond " +
                "directly to token totals."
            )

            Divider()

            Text(
                "Claude limits update during supported " +
                "Claude Code activity. Older readings may " +
                "not reflect your current allowance."
            )

            Divider()

            Text(
                "Notification thresholds are set at " +
                "80%, 95%, and 100%."
            )
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .houndCard()
    }
}
