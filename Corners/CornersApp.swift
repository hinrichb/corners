//
//  CornersApp.swift
//  Corners
//
//  AppKit reads a window corner radius from the global preferences each time
//  an app launches: NSConvolutionOverride1 for windows, sheets and alerts, and
//  NSConvolutionOverride2 for panels and utility windows. Both keys are private
//  and undocumented. Corners writes them, the same as `defaults write -g`,
//  with no code injection and no need to turn off System Integrity Protection.
//

import SwiftUI

@main
struct CornersApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var store = CornerStore()

    var body: some Scene {
        Window("Corners", id: "main") {
            ContentView()
                .environment(store)
                .preferredColorScheme(.light)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .windowBackgroundDragBehavior(.enabled)
        .defaultPosition(.center)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}

/// The setting lives in the preferences, so there is nothing to keep running.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct Preset: Identifiable, Equatable {
    let name: String
    let detail: String
    /// `nil` removes the keys, so macOS picks its own radius.
    let radius: Double?
    var id: String { name }
    var value: Double { radius ?? CornerStore.systemRadius }

    static let all = [
        Preset(name: "Square", detail: "No rounding at all", radius: 0),
        Preset(name: "Sequoia", detail: "Like macOS 15 and earlier", radius: 10),
        Preset(name: "Default", detail: "Whatever this macOS picks", radius: nil),
        Preset(name: "Tahoe", detail: "Like macOS 26, in step with round buttons", radius: 26),
    ]
}

@Observable
final class CornerStore {
    static let range: ClosedRange<Double> = 0...40
    /// What macOS uses with no override: 16 pt since macOS 27, 26 pt on Tahoe.
    static let systemRadius: Double =
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 ? 16 : 26

    /// The radius being chosen; `nil` means the system default.
    var draft: Double?
    private(set) var active: Double?
    private(set) var activePanels: Double?
    private(set) var staleApps: [NSRunningApplication] = []
    private(set) var restarting: Set<pid_t> = []

    private var appliedAt = UserDefaults.standard.object(forKey: "appliedAt") as? Date {
        didSet { UserDefaults.standard.set(appliedAt, forKey: "appliedAt") }
    }

    init() {
        reload()
        draft = active
        #if DEBUG
        // `-previewRadius 10` starts with that radius chosen, for screenshots.
        if UserDefaults.standard.object(forKey: "previewRadius") != nil { choose(UserDefaults.standard.double(forKey: "previewRadius")) }
        #endif

        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshApps() }
            }
        }
        // Someone may have used `defaults` while Corners was in the background.
        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    var shownRadius: Double { draft ?? Self.systemRadius }
    var hasApplied: Bool { appliedAt != nil }
    /// Panels always follow windows, so a mismatch left by `defaults` counts as a change.
    var hasChanges: Bool { draft != active || activePanels != active }
    var selectedPreset: Preset? { Preset.all.first { normalized($0.radius) == draft } }
    var activeLabel: String { active.map { "Active: \(Int($0)) pt" } ?? "Active: Default" }

    /// Landing on the system's own radius means "no override", so a later
    /// macOS can still choose for itself.
    func choose(_ radius: Double?) { draft = normalized(radius) }

    private func normalized(_ radius: Double?) -> Double? {
        guard let rounded = radius?.rounded(), rounded != Self.systemRadius else { return nil }
        return rounded
    }

    // MARK: Preferences

    func apply() {
        write("NSConvolutionOverride1", draft)
        write("NSConvolutionOverride2", draft)
        appliedAt = Date()
        reload()
    }

    private func write(_ key: String, _ radius: Double?) {
        // AppKit ignores 0, so the smallest value that still counts means square.
        let value = radius.map { NSNumber(value: max($0, 0.01)) }
        CFPreferencesSetValue(key as CFString, value, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }

    private func read(_ key: String) -> Double? {
        let value = CFPreferencesCopyValue(key as CFString, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return (value as? NSNumber).map { $0.doubleValue < 0.5 ? 0 : $0.doubleValue.rounded() }
    }

    func reload() {
        CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        active = read("NSConvolutionOverride1")
        activePanels = read("NSConvolutionOverride2")
        refreshApps()
    }

    // MARK: Running apps

    /// Apps that launched before the last change still have the old corners.
    func refreshApps() {
        guard let appliedAt else { staleApps = []; return }
        let own = ProcessInfo.processInfo.processIdentifier
        staleApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.processIdentifier != own && $0.bundleURL != nil
                && !$0.isTerminated && ($0.launchDate ?? .distantPast) < appliedAt }
            .sorted { ($0.localizedName ?? "").localizedStandardCompare($1.localizedName ?? "") == .orderedAscending }
    }

    /// Quits politely, so the app can ask about unsaved work, and reopens it
    /// once it is gone. If it does not quit, it is left alone.
    func restart(_ app: NSRunningApplication) {
        guard let url = app.bundleURL, restarting.insert(app.processIdentifier).inserted else { return }
        app.terminate()
        Task {
            for _ in 0..<120 {
                if app.isTerminated { break }
                try? await Task.sleep(for: .milliseconds(150))
            }
            if app.isTerminated {
                let configuration = NSWorkspace.OpenConfiguration()
                configuration.activates = false
                _ = try? await NSWorkspace.shared.openApplication(at: url, configuration: configuration)
            }
            restarting.remove(app.processIdentifier)
            refreshApps()
        }
    }

    func restartAll() { staleApps.forEach(restart) }
}
