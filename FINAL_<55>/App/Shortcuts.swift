import AppIntents

/// "Find a restroom with PeePal", from Siri, Spotlight or the Action button
struct FindRestroomIntent: AppIntent {
    static var title: LocalizedStringResource = "Find a Restroom"
    static var description = IntentDescription("Opens the best restroom near you that is open now.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppModel.current?.showBestNow()
        return .result()
    }
}

struct PeePalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: FindRestroomIntent(),
            phrases: ["Find a restroom with \(.applicationName)", "Nearest restroom in \(.applicationName)"],
            shortTitle: "Find a restroom",
            systemImageName: "toilet.fill"
        )
    }
}
