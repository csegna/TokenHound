import WidgetKit
import SwiftUI

@main
struct UsageWidgetExtensionBundle: WidgetBundle {

    var body: some Widget {

        UsageWidgetExtension(mode: .combined)

        UsageWidgetExtension(mode: .openAI)

        UsageWidgetExtension(mode: .claude)

        UsageWidgetExtension(mode: .limits)
    }
}
