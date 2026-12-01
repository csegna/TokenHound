import SwiftUI
import UserNotifications

struct NotificationSettingsView: View {

    @State private var status = ""
    @State private var enabled = false

    var body: some View {

        Section("Usage Notifications") {

            HStack {
                Label(
                    "Notification status",
                    systemImage: "bell.badge"
                )

                Spacer()

                Text(enabled ? "Enabled" : "Disabled")
                    .foregroundStyle(
                        enabled ? Color.green : Color.secondary
                    )
            }

            Button("Enable Usage Notifications") {

                Task {
                    do {
                        enabled = try await
                            UsageNotifications.requestPermission()

                        status = enabled
                            ? "Notifications enabled."
                            : "Permission denied."

                    } catch {
                        status = error.localizedDescription
                    }
                }
            }

            Button("Send Test Notification") {

                Task {
                    do {
                        try await UsageNotifications.sendTest()

                        status = "Return to your home screen."
                    } catch {
                        status = error.localizedDescription
                    }
                }
            }
            .disabled(!enabled)

            Text(
                "Alerts at 80%, 95%, and 100% usage " +
                "for OpenAI and Claude."
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            if !status.isEmpty {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .task {
            let settings = await UNUserNotificationCenter
                .current()
                .notificationSettings()

            enabled =
                settings.authorizationStatus == .authorized ||
                settings.authorizationStatus == .provisional
        }
    }
}
