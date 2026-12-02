//
//  test-settings.swift — headless harness for the Settings window and
//  the popover panel: Reset restores engine defaults, the last pane is
//  remembered, pane controls are the right kind (steppers, not sliders),
//  and the panel stays within its size budget; the panel base carries an
//  opaque dark layer fill and card fills resolve dark under a light
//  ambient appearance (Sashay 0.5.2 port — no vibrancy base, no unscoped
//  .cgColor). Builds the real controllers against a temp store; no window
//  server, no runloop spin.
//
//  Run:  swiftc -parse-as-library -D SKIP_APP_MAIN \
//          -F "$(pwd)/Frameworks" \
//          -Xlinker -rpath -Xlinker "@executable_path/../Frameworks" \
//          -framework AppKit -framework Sparkle \
//          -o build/settingstest Tally.swift ActivityEngine.swift FocusEngine.swift \
//             License.swift tools/test-settings.swift \
//        && ./build/settingstest   (exit 0 = all pass)
//

import AppKit
import Sparkle

@main
enum SettingsTest {

    static var pass = true

    static func check(_ name: String, _ ok: Bool) {
        print("\(ok ? "PASS" : "FAIL") \(name)")
        if !ok { pass = false }
    }

    static func allViews(_ view: NSView) -> [NSView] {
        [view] + view.subviews.flatMap(allViews)
    }

    /// The sidebar nav button's accessibilityLabel is the stable selector —
    /// never match on button title (NavButton renders its own label view).
    static func navButton(in view: NSView, titled title: String) -> NSButton? {
        allViews(view).compactMap { $0 as? NSButton }
            .first { $0.accessibilityLabel() == "Settings, \(title) section" }
    }

    /// Hides/reveals the pane by clicking its sidebar nav button, as a user does.
    static func navigate(_ wc: SettingsWindowController, _ title: String) {
        navButton(in: wc.window!.contentView!, titled: title)?.performClick(nil)
        wc.window?.contentView?.layoutSubtreeIfNeeded()
    }

    static func main() {
        // Hermetic runs: wipe this binary's persistent defaults domain.
        let domain = Bundle.main.bundleIdentifier
            ?? URL(fileURLWithPath: CommandLine.arguments[0]).lastPathComponent
        UserDefaults.standard.removePersistentDomain(forName: domain)

        _ = NSApplication.shared
        let store = FileManager.default.temporaryDirectory
            .appendingPathComponent("tallyho-settings-\(UUID().uuidString)")
        let activity = ActivityEngine(storeDirectory: store, autostart: false)
        let focus = FocusEngine(activity: activity)
        let updater = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)

        // --- Panel: compact, no switches/sliders, distinct pause labels ---
        let panel = PanelController(activity: activity, focus: focus, updater: updater)
        _ = panel.view
        panel.view.layoutSubtreeIfNeeded()
        let pv = allViews(panel.view)
        let h = panel.view.fittingSize.height
        check("panel height ≤ 460pt (was 754–1071)", h <= 460)
        check("panel has no NSSwitch", pv.compactMap { $0 as? NSSwitch }.isEmpty)
        check("panel has no NSSlider", pv.compactMap { $0 as? NSSlider }.isEmpty)
        let titles = pv.compactMap { $0 as? NSButton }.map(\.title)
        check("tracking toggle is labelled distinctly from timer pause",
              titles.contains("Pause tracking") && titles.filter { $0 == "Pause" }.count == 1)
        check("panel links to Settings…", titles.contains("Settings…"))

        // --- Opaque dark base + dark-resolved card fills (Sashay 0.5.2 port) ---
        // The panel base must never rely on popover vibrancy compositing — at
        // login-time first shows the vibrancy rendered a flat light gray
        // until the first click forced a re-composite.
        func luminance(_ cg: CGColor) -> Double? {
            guard let c = NSColor(cgColor: cg)?.usingColorSpace(.sRGB) else { return nil }
            return 0.2126 * Double(c.redComponent)
                 + 0.7152 * Double(c.greenComponent)
                 + 0.0722 * Double(c.blueComponent)
        }
        if let base = panel.view.layer?.backgroundColor, let lum = luminance(base) {
            let baseOK = lum > 0.05 && lum < 0.30
            if !baseOK { print(String(format: "FAIL panel base fill lum=%.3f, want dark", lum)) }
            check("panel base has an opaque dark layer fill", baseOK)
        } else {
            check("panel base has an opaque dark layer fill", false)
        }
        // Card fills resolve dark regardless of ambient appearance: a
        // light-mode Mac used to get light cards (unscoped .cgColor snapshots
        // follow the ambient drawing appearance) on the pinned-dark panel.
        // NSApp.appearance alone doesn't move unhosted unscoped resolution,
        // so the panel is also loaded inside a scoped light drawing
        // appearance — the fills must still resolve dark on any machine.
        NSApp.appearance = NSAppearance(named: .aqua)
        let lightPanel = PanelController(activity: activity, focus: focus, updater: updater)
        NSAppearance(named: .aqua)?.performAsCurrentDrawingAppearance {
            _ = lightPanel.view
        }
        lightPanel.view.layoutSubtreeIfNeeded()
        var cardDark = false
        func walk(_ view: NSView) {
            if let layer = view.layer, layer.cornerRadius == 10,
               let bg = layer.backgroundColor, let lum = luminance(bg) {
                cardDark = cardDark || (lum > 0.05 && lum < 0.30)
            }
            view.subviews.forEach(walk)
        }
        walk(lightPanel.view)
        check("a card fill resolves dark under a light ambient appearance", cardDark)
        NSApp.appearance = nil

        // --- Settings: last pane remembered across navigation ---
        let wc = SettingsWindowController(activity: activity, focus: focus, updater: updater)
        _ = wc.window
        wc.window?.contentView?.layoutSubtreeIfNeeded()
        check("settings opens on General by default",
              UserDefaults.standard.integer(forKey: SettingsDefaults.lastPane)
                == SettingsWindowController.Section.general.rawValue)
        navigate(wc, "Focus")
        check("navigating to Focus persists lastPane",
              UserDefaults.standard.integer(forKey: SettingsDefaults.lastPane)
                == SettingsWindowController.Section.focus.rawValue)
        let fv = allViews(wc.window!.contentView!)
        check("Focus pane uses steppers, not sliders",
              fv.compactMap { $0 as? NSStepper }.count == 4
              && fv.compactMap { $0 as? NSSlider }.isEmpty)

        // --- A FRESH controller restores the persisted pane ---
        // Regressing init back to select(.general) must fail here, not just
        // re-check that navigation wrote the default.
        let wc2 = SettingsWindowController(activity: activity, focus: focus, updater: updater)
        _ = wc2.window
        wc2.window?.contentView?.layoutSubtreeIfNeeded()
        check("fresh settings window restores the Focus pane",
              allViews(wc2.window!.contentView!).compactMap { $0 as? NSStepper }.count == 4)
        wc2.window?.close()

        // --- Tracking: quick classify + rule CRUD are real UI, not copy ---
        // Seed an unclassified app through the real store, then drive the
        // actual picker, Classify, and Remove buttons.
        DayStore(directory: store).flush(
            ActivitySegment(start: Date().addingTimeInterval(-120), end: Date(),
                            app: "com.example.orphan", title: "", category: "Other"))
        navigate(wc, "Tracking")
        var trackingViews = allViews(wc.window!.contentView!)
        let appPickers = trackingViews.compactMap { $0 as? NSPopUpButton }
            .filter { $0.accessibilityLabel() == "Pick an app to classify" }
        check("unclassified app surfaces in the Tracking pane", appPickers.count == 1)
        if !appPickers.isEmpty {
            let classify = trackingViews.compactMap { $0 as? NSButton }
                .first { $0.title == "Classify" }
            check("Classify button present", classify != nil)
            if let classify = classify {
                let before = activity.rules.count
                classify.performClick(nil)
                wc.window?.contentView?.layoutSubtreeIfNeeded()
                check("Classify adds a rule via the real button",
                      activity.rules.count == before + 1
                      && activity.rules.contains { $0.pattern == "orphan" })
                trackingViews = allViews(wc.window!.contentView!)
                let remove = trackingViews.compactMap { $0 as? NSButton }
                    .first { $0.accessibilityLabel() == "Remove rule orphan" }
                check("new rule renders in the rules list", remove != nil)
                if let remove = remove {
                    remove.performClick(nil)
                    wc.window?.contentView?.layoutSubtreeIfNeeded()
                    check("Remove button deletes the rule",
                          !activity.rules.contains { $0.pattern == "orphan" })
                }
            }
        }

        // --- Reset: dirties every setting, then restores defaults ---
        let baselineRules = activity.rules.count
        focus.focusMinutes = 47
        focus.breakMinutes = 11
        focus.longBreakMinutes = 29
        focus.longBreakCadence = 6
        activity.addRule(pattern: "probe-app", categoryName: "Work")
        activity.enabled = false
        navigate(wc, "General")
        guard let reset = allViews(wc.window!.contentView!).compactMap({ $0 as? NSButton })
            .first(where: { $0.title == "Reset" }) else {
            check("General pane exposes Reset", false)
            exit(1)
        }
        reset.performClick(nil)
        check("reset restores focus minutes", Int(focus.focusMinutes) == 25)
        check("reset restores break minutes", Int(focus.breakMinutes) == 5)
        check("reset restores long-break minutes", Int(focus.longBreakMinutes) == 15)
        check("reset restores cadence", focus.longBreakCadence == 4)
        check("reset removes added rules", activity.rules.count == baselineRules)
        check("reset re-enables tracking", activity.enabled)
        check("reset persists (fresh engine sees defaults)",
              Int(FocusEngine(activity: activity).focusMinutes) == 25)

        // --- Reset on a fresh engine is a no-op, not a crash ---
        activity.resetSettings()
        check("second reset is idempotent",
              Int(focus.focusMinutes) == 25 && activity.rules.count == baselineRules)

        print(pass ? "✓ all settings tests passed" : "✗ settings tests FAILED")
        exit(pass ? 0 : 1)
    }
}
