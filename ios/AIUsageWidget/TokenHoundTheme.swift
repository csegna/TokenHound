import SwiftUI

enum TokenHoundTheme {

    static let background = Color.black

    static let card = Color(
        red: 0.085,
        green: 0.085,
        blue: 0.095
    )

    static let accent = Color(
        red: 1.0,
        green: 0.46,
        blue: 0.15
    )

    static let silver = Color(
        red: 0.82,
        green: 0.84,
        blue: 0.87
    )

    static let border = Color.white.opacity(0.09)

    static func limitColor(_ percent: Double) -> Color {
        if percent >= 95 { return .red }
        if percent >= 80 { return accent }
        return silver
    }
}

struct HoundCard: ViewModifier {

    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .background(
                TokenHoundTheme.card,
                in: RoundedRectangle(cornerRadius: 22)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(
                        TokenHoundTheme.border,
                        lineWidth: 1
                    )
            }
    }
}

extension View {

    func houndCard() -> some View {
        modifier(HoundCard())
    }
}

struct HoundLimit: View {

    let title: String
    let limit: UsageLimit?
    let color: Color

    var body: some View {

        VStack(alignment: .leading, spacing: 7) {

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            if let limit, limit.resetDate > Date() {

                Text("\(Int(limit.usedPercent))%")
                    .font(.system(
                        size: 27,
                        weight: .semibold,
                        design: .rounded
                    ))
                    .foregroundStyle(color)

                ProgressView(
                    value: min(100, max(0, limit.usedPercent)),
                    total: 100
                )
                .tint(
                    limit.usedPercent >= 95 ? .red : color
                )

                Text("\(Int(limit.remainingPercent))% remaining")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                HStack(spacing: 3) {
                    Text("Resets in")
                    Text(limit.resetDate, style: .relative)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            } else {

                Text("—")
                    .font(.title.bold())

                Text("Awaiting fresh data")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct HoundFreshness: View {

    let timestamp: String?

    private var date: Date? {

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

    var body: some View {

        TimelineView(.periodic(from: .now, by: 60)) { context in

            HStack(spacing: 5) {

                if let date {

                    let fresh =
                        context.date.timeIntervalSince(date) <= 1800

                    Circle()
                        .fill(fresh ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)

                    Text(fresh ? "Updated" : "Last updated")

                    Text(date, style: .relative)

                    Text("ago")

                    if !fresh {
                        Text("· Stale")
                            .foregroundStyle(.orange)
                    }

                } else {

                    Text("Collection time unavailable")
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
}
