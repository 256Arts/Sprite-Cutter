import SwiftUI

enum AppID: Int {
    case spritePencil = 1437835952
}

/// Destination ids the App Store event link's `destination` query item may name.
///
/// `importSpritesheet` is the only other screen this single-view app has to route to — the file
/// importer sheet `CutterView` already shows from its drop target / toolbar.
enum AppStoreEventDestination: String {
    case importSpritesheet = "import"
}

/// What an App Store event universal link asked for, once parsed.
struct AppStoreEventLink: Equatable {
    /// Decoded, user-visible plain text — never a localization key. `nil` falls back to the
    /// generic "Event Intro" title.
    var title: String?
    /// `nil` on a bare or unrecognized `destination` value, which keeps the generic intro with no
    /// navigation — the same behavior as before this link grew query items.
    var destination: AppStoreEventDestination?
}

@main
struct Sprite_CutterApp: App {

    @State private var showingEvent = false
    @State private var eventTitle: String?
    /// Parsed from the link immediately; not handed to `CutterView` until the intro alert is
    /// dismissed, so the title shows "above" the destination rather than racing its navigation.
    @State private var pendingDestination: AppStoreEventDestination?
    @State private var confirmedDestination: AppStoreEventDestination?

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                CutterView(eventDestination: $confirmedDestination)
            }
            .alert(eventTitle.map { Text(verbatim: $0) } ?? Text("Event Intro"), isPresented: $showingEvent) {
                Button("OK", role: .close) {
                    confirmedDestination = pendingDestination
                }
            } message: {
                Text("Now let's celebrate by dropping in a spritesheet and trying out the new features!")
            }
            .onOpenURL { url in
                guard let link = Self.parseAppStoreEventLink(url) else { return }
                eventTitle = link.title
                pendingDestination = link.destination
                showingEvent = true
            }
            .screenshotWindowSize()   // a no-op unless launched with -screenshotMode
            .screenshotModeStatus()   // a no-op unless launched with -screenshotMode
        }
        .defaultSize(width: 500, height: 650)
        #if os(macOS)
        // `.contentSize` only for a screenshot run, where `screenshotWindowSize()` has fixed the
        // content and the window has to take it.
        .windowResizability(ScreenshotMode.isActive ? .contentSize : .automatic)
        .restorationBehavior(ScreenshotMode.isActive ? .disabled : .automatic)
        #endif
        .commands {
            ImportCommand()
            CommandGroup(after: .help) {
                Self.links()
            }
        }
    }
    
    /// Parses an incoming URL as the App Store event link, or returns `nil` for everything else —
    /// including this app's own domain at any other path, which stays unhandled rather than
    /// matching loosely.
    ///
    /// Canonical link: `https://www.256arts.com/spritecutter/appstoreevent`, with optional
    /// `title` (plain text, shown in place of "Event Intro") and `destination` (`import`) query
    /// items. A malformed or duplicated query item is just ignored — the first `title` and first
    /// `destination` win, and an unrecognized `destination` falls back to `nil` (generic intro,
    /// no navigation) rather than failing the whole link.
    static func parseAppStoreEventLink(_ url: URL) -> AppStoreEventLink? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == "https",
              components.host?.lowercased() == "www.256arts.com" else { return nil }
        guard components.path == "/spritecutter/appstoreevent" else { return nil }

        let queryItems = components.queryItems ?? []
        let title = queryItems.first(where: { $0.name == "title" })?.value.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
        let destination = queryItems.first(where: { $0.name == "destination" })?.value
            .flatMap(AppStoreEventDestination.init(rawValue:))
        return AppStoreEventLink(title: title, destination: destination)
    }

    @ViewBuilder
    static func links() -> some View {
        Link(destination: URL(string: "https://www.256arts.com/")!) {
            Label("Developer Website", systemImage: "safari")
        }
        Link(destination: URL(string: "https://www.256arts.com/joincommunity/")!) {
            Label("Join Community", systemImage: "bubble.left.and.bubble.right")
        }
        Link(destination: URL(string: "https://github.com/256Arts/Sprite-Cutter")!) {
            Label("Contribute on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
        }
    }
    
}

/// File > Import Spritesheet… (⌘O). A `Commands` builder cannot reach a view's `@State`, so it flips
/// the focused window's import flag, which `CutterView` publishes as a focused scene value.
private struct ImportCommand: Commands {
    
    @FocusedBinding(\.showingImport) private var showingImport
    
    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Import Spritesheet…") {
                showingImport = true
            }
            .keyboardShortcut("o")
            .disabled(showingImport == nil)
        }
    }
    
}

extension FocusedValues {
    @Entry var showingImport: Binding<Bool>?
}
