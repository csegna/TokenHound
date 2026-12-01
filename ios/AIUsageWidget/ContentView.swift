import SwiftUI
import WidgetKit

struct ContentView: View {

    @State private var usage: UsageData?
    @State private var accessKey = ""
    @State private var connected = false
    @State private var loading = false
    @State private var selectedTab = 0
    @State private var status = "Not connected"

    // MARK: - Navigation

    var body: some View {

        TabView(selection: $selectedTab) {

            dashboardPage("TokenHound") {

                if let usage {
                    OverviewView(usage: usage)
                } else {
                    emptyState
                }
            }
            .tabItem {
                Label("Overview", systemImage: "house.fill")
            }
            .tag(0)

            dashboardPage("Analytics") {

                if let usage {
                    AnalyticsView(usage: usage)
                } else {
                    emptyState
                }
            }
            .tabItem {
                Label("Analytics", systemImage: "chart.bar.xaxis")
            }
            .tag(1)

            dashboardPage("Limits") {

                if let usage {
                    LimitsView(usage: usage)
                } else {
                    emptyState
                }
            }
            .tabItem {
                Label("Limits", systemImage: "gauge.with.dots.needle.50percent")
            }
            .tag(2)

            settingsPage
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(3)
        }
        .tint(TokenHoundTheme.accent)
        .preferredColorScheme(.dark)
        .task {

            if DemoUsage.enabled {
                await refresh(force: false)
            } else if SecureStorage.load() != nil {

                loadCache()

                await refresh(force: false)

            } else {

                status = "Enter your server access key"
            }
        }
    }

    // MARK: - Dashboard Container

    private func dashboardPage<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {

        NavigationStack {

            ScrollView {

                VStack(alignment: .leading, spacing: 18) {

                    if DemoUsage.enabled {
                        demoBanner
                    } else {
                        connectionBanner
                    }

                    content()
                }
                .padding(16)
                .padding(.bottom, 16)
            }
            .background(TokenHoundTheme.background)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .topBarTrailing) {

                    Button {

                        Task {
                            await refresh(force: true)
                        }

                    } label: {

                        if loading {

                            ProgressView()

                        } else {

                            Image(systemName: "arrow.clockwise")
                                .font(.system(
                                    size: 18,
                                    weight: .semibold
                                ))
                        }
                    }
                    .disabled(loading)
                    .accessibilityLabel("Refresh usage")
                }
            }
            .refreshable {
                await refresh(force: true)
            }
        }
    }

    // MARK: - Connection Status

    private var demoBanner: some View {

        HStack(spacing: 12) {

            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(TokenHoundTheme.accent)

            VStack(alignment: .leading, spacing: 4) {

                Text("Demo Mode")
                    .font(.subheadline.weight(.semibold))

                Text("Sample data · No account required")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .houndCard()
    }

    private var connectionBanner: some View {

        HStack(spacing: 12) {

            Circle()
                .fill(
                    connected
                    ? Color.green
                    : usage != nil
                    ? Color.orange
                    : Color.gray
                )
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 4) {

                Text(
                    loading
                    ? "Connecting"
                    : connected
                    ? "Connected"
                    : usage != nil
                    ? "Offline mode"
                    : "Not connected"
                )
                .font(.subheadline.weight(.semibold))

                if let usage {
                    HoundFreshness(timestamp: usage.updatedAt)
                }

                Text(status)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            if loading {

                ProgressView()

            } else {

                Image(
                    systemName: connected
                    ? "lock.shield"
                    : "wifi.slash"
                )
                .foregroundStyle(
                    connected ? Color.green : Color.secondary
                )
            }
        }
        .houndCard()
    }

    // MARK: - Empty State

    private var emptyState: some View {

        VStack(spacing: 18) {

            Image("TokenHoundLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)

            Text("No Usage Data")
                .font(.title2.bold())

            Text(
                "Connect to your Mac to start tracking " +
                "your AI usage."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button("Connection Settings") {
                selectedTab = 3
            }
            .buttonStyle(.borderedProminent)
            .tint(TokenHoundTheme.accent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .houndCard()
    }

    // MARK: - Settings

    private var settingsPage: some View {

        NavigationStack {

            Form {

                Section {

                    VStack(spacing: 8) {

                        Image(systemName: "chart.bar.xaxis")
                            .font(.system(size: 34))
                            .foregroundStyle(TokenHoundTheme.accent)

                        HStack(spacing: 0) {

                            Text("Token")
                                .foregroundStyle(.white)

                            Text("Hound")
                                .foregroundStyle(
                                    TokenHoundTheme.accent
                                )
                        }
                        .font(.system(size: 28, weight: .bold))

                        Text("Track every token.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .listRowBackground(Color.clear)

                if DemoUsage.enabled {

                    Section("Demo Mode") {

                        Label(
                            "Standalone demonstration",
                            systemImage: "sparkles"
                        )
                        .foregroundStyle(TokenHoundTheme.accent)

                        Text(
                            "All usage statistics are fictional. " +
                            "No server, credentials or internet " +
                            "connection is required."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Button("Refresh Demo Data") {
                            Task {
                                await refresh(force: true)
                            }
                        }
                    }

                } else {

                Section("Connection") {

                    HStack {

                        Label(
                            "Server status",
                            systemImage: "network"
                        )

                        Spacer()

                        Text(connected ? "Connected" : "Offline")
                            .foregroundStyle(
                                connected ? Color.green : Color.orange
                            )
                    }

                    HStack {

                        Text("Network")

                        Spacer()

                        Text("Private Tailscale")
                            .foregroundStyle(.secondary)
                    }

                    HStack {

                        Text("Server")

                        Spacer()

                        Text("Personal Mac")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }

                    Button("Refresh Usage Data") {

                        Task {
                            await refresh(force: true)
                        }
                    }
                    .disabled(loading)

                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Authentication") {

                    SecureField(
                        "Server access key",
                        text: $accessKey
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                    Button("Save and Connect") {
                        saveAccessKey()
                    }
                    .disabled(
                        loading ||
                        accessKey.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty
                    )
                }

                NotificationSettingsView()

                Section("Data and Privacy") {

                    Label(
                        "Encrypted HTTPS connection",
                        systemImage: "lock.shield"
                    )

                    Label(
                        "Secure Keychain storage",
                        systemImage: "key"
                    )

                    Label(
                        "Private local collection",
                        systemImage: "desktopcomputer"
                    )

                    Text(
                        "TokenHound receives usage statistics " +
                        "from your personal Mac. It does not " +
                        "need your AI account passwords."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Button("Clear Offline Cache") {
                        clearCache()
                    }
                    .disabled(loading)

                    Button(
                        "Remove Access Key",
                        role: .destructive
                    ) {

                        SecureStorage.delete()

                        clearCache()

                        usage = nil
                        connected = false
                        accessKey = ""
                        status = "Access key removed"
                    }
                    .disabled(loading)
                }

                }

                Section("About") {

                    HStack {

                        Text("Version")

                        Spacer()

                        Text(
                            Bundle.main.object(
                                forInfoDictionaryKey:
                                    "CFBundleShortVersionString"
                            ) as? String ?? "1.0"
                        )
                        .foregroundStyle(.secondary)
                    }

                    HStack {

                        Text("Application")

                        Spacer()

                        Text("TokenHound")
                            .foregroundStyle(.secondary)
                    }

                    Text(
                        "A personal AI usage analytics platform " +
                        "built with SwiftUI, WidgetKit and Python."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Text(
                        DemoUsage.enabled
                        ? "This portfolio edition uses simulated usage data."
                        : "Fresh collection requires your Mac to " +
                          "be awake and connected. Offline mode " +
                          "displays your last saved snapshot."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(TokenHoundTheme.background)
            .navigationTitle("Settings")
        }
    }

    // MARK: - Authentication

    @MainActor
    private func saveAccessKey() {

        let key = accessKey.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !key.isEmpty else { return }

        do {

            try SecureStorage.save(key)

            clearCache()

            usage = nil
            connected = false
            accessKey = ""

            selectedTab = 0

            Task {
                await refresh(force: false)
            }

        } catch {

            status = "Keychain error: " +
                error.localizedDescription
        }
    }

    // MARK: - Offline Cache

    private var cacheURL: URL? {

        FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first?.appendingPathComponent(
            "tokenhound-offline.json"
        )
    }

    private func saveCache(_ latest: UsageData) {

        guard let url = cacheURL else { return }

        do {

            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            let data = try JSONEncoder().encode(latest)

            try data.write(
                to: url,
                options: [
                    .atomic,
                    .completeFileProtectionUntilFirstUserAuthentication
                ]
            )

        } catch {

            print("TokenHound cache could not be saved.")
        }
    }

    private func loadCache() {

        guard let url = cacheURL,
              let data = try? Data(contentsOf: url),
              let cached = try? UsageData.decode(data)
        else { return }

        usage = cached
        status = "Showing saved statistics"
    }

    private func clearCache() {

        if let url = cacheURL,
           FileManager.default.fileExists(atPath: url.path) {

            do {
                try FileManager.default.removeItem(at: url)
            } catch {
                status = "Unable to remove offline cache"
                return
            }
        }

        status = "Offline cache cleared"
    }

    // MARK: - Data Synchronization

    @MainActor
    private func refresh(force: Bool) async {

        guard !loading else { return }

        if DemoUsage.enabled {

            usage = DemoUsage.snapshot()
            connected = false
            status = "Demo data loaded"

            if force {
                WidgetCenter.shared.reloadAllTimelines()
            }

            return
        }

        guard let key = SecureStorage.load() else {

            connected = false
            status = "Enter your server access key"
            return
        }

        loading = true
        status = force
            ? "Collecting usage..."
            : "Connecting to Mac..."

        defer {
            loading = false
        }

        do {

            let latest: UsageData
            var cooldown = false

            do {

                latest = try await UsageClient.fetch(
                    accessKey: key,
                    refresh: force
                )

            } catch UsageClientError.serverError(let code)
                where code == 429 {

                cooldown = true

                latest = try await UsageClient.fetch(
                    accessKey: key
                )
            }

            usage = latest
            connected = true

            status = cooldown
                ? "Cooldown active — latest saved snapshot"
                : "Statistics synchronized"

            saveCache(latest)

            await UsageNotifications.check(latest)

            WidgetCenter.shared.reloadAllTimelines()

        } catch {

            connected = false

            if usage == nil {
                loadCache()
            }

            status = usage != nil
                ? "Mac unavailable — showing saved data"
                : "Unable to connect to Mac"
        }
    }
}

#Preview {
    ContentView()
}
