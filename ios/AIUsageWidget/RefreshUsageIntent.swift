import AppIntents
import WidgetKit
import Foundation

struct RefreshUsageIntent: AppIntent {

    static var title: LocalizedStringResource =
        "Refresh AI Usage"

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {

        if DemoUsage.enabled {
            WidgetCenter.shared.reloadAllTimelines()
            return .result()
        }

        guard let key = SecureStorage.load() else {
            throw UsageClientError.unauthorized
        }

        let latest: UsageData

        do {
            latest = try await UsageClient.fetch(
                accessKey: key,
                refresh: true
            )

        } catch UsageClientError.serverError(let code)
            where code == 429 {

            latest = try await UsageClient.fetch(
                accessKey: key
            )
        }

        await UsageNotifications.check(latest)

        WidgetCenter.shared.reloadAllTimelines()

        return .result()
    }
}
