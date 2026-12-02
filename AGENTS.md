# Tally

Local-only macOS menubar time tracker — where did your day go, without telling
anyone. Part of the Sashay Portfolio; read `/Users/cjazinski/Sashay/AGENTS.md`
first — it is the portfolio law and applies here in full.

## App-specific rules (on top of portfolio law)

- **Two files per engine, one chassis.** `ActivityEngine.swift` (tracking,
  classification, day store) and `FocusEngine.swift` (pomodoro state machine)
  never import AppKit UI; `Tally.swift` is the only file that touches
  AppKit controls. Keep it that way.
- **Panel budget: 344pt wide, height ≤ 460pt.** The popover shows live state
  only — status, day strip, top categories, focus timer, end-of-session card.
  Settings, licensing, rule editing live in the Settings window. Zero
  `NSSwitch`/`NSSSlider` in the popover (steppers in the Settings Focus pane).
  `tools/test-settings.swift` enforces all of this — run it.
- **No direct UserDefaults reads in hot loops.** Engines cache settings on
  init and reload on `didChangeNotification` (see `cachedRules`,
  `cachedFocusSeconds`). `resetSettings()` on each engine removes its keys
  and reloads from registered defaults.
- **GCD DispatchSource timers, never RunLoop Timer** (portfolio law; see
  `installPollTimer`, `installTimer`).
- **Focus sessions override activity classification** — while a session
  runs, all time logs as "Focus"/"Rest" via `ActivityEngine.setOverride(_:)`.
  Never classify inside FocusEngine.
- **Ed25519 license keys are shared with Sashay** (`License.swift`, key
  prefix `SASHAY1`). Never phone home to validate.
- **Never run build.sh / tools/notarize.sh / tools/generate-appcast.sh from
  agent sessions** — the release fleet owns them after verification.
  Harnesses (`tools/test-engine.swift`, `tools/test-settings.swift`) are
  safe: headless, temp stores, hermetic defaults domains.

## Common Mistakes That Shipped Bugs

Scars ported from Sashay 0.5.2 — same chassis, same failure modes. (Two of
Sashay 0.5.2's other fixes don't apply here: Tally has no Pro-gated UI
controls, and its engine only *measures* idle — it never posts synthetic
events.)

| Bug                                          | Root cause                                                                                 | Rule it created                                                                                                  |
| -------------------------------------------- | ------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------- |
| Popover background light on login-time first show | The panel base was the popover's vibrancy, which composites against an immature backdrop until the first re-composite | Pin an opaque dark-resolved semantic fill on the content view (`darkCGColor(.underPageBackgroundColor)`); never rely on popover vibrancy for the panel base |
| Light cards on light-mode Macs | Layer fills snapshot unscoped `.cgColor` at build time — resolution follows the system appearance, not the pinned dark Aqua | Resolve every layer-backed fill through the pinned dark appearance (`darkCGColor(.controlBackgroundColor)` etc.) — harness asserts card luminance under a light ambient appearance |

## Harnesses

```
# Engine: classification, redaction, store, focus state machine
swiftc -parse-as-library -O \
  -F "$(pwd)/Frameworks" \
  -Xlinker -rpath -Xlinker "@executable_path/../Frameworks" \
  -framework AppKit -framework CoreGraphics -framework ApplicationServices \
  -o build/enginetest ActivityEngine.swift FocusEngine.swift tools/test-engine.swift \
  && ./build/enginetest

# Settings window + panel: size budget, no switches/sliders, Reset, last-pane
swiftc -parse-as-library -D SKIP_APP_MAIN \
  -F "$(pwd)/Frameworks" \
  -Xlinker -rpath -Xlinker "@executable_path/../Frameworks" \
  -framework AppKit -framework Sparkle \
  -o build/settingstest Tally.swift ActivityEngine.swift FocusEngine.swift \
     License.swift tools/test-settings.swift \
  && ./build/settingstest
```

Both must pass before any commit. Typecheck first:

```
swiftc -typecheck -parse-as-library -D SKIP_APP_MAIN \
  -F "$(pwd)/Frameworks" \
  Tally.swift ActivityEngine.swift FocusEngine.swift License.swift
```

`compile_commands.json` at the repo root gives SourceKit the same flags.
