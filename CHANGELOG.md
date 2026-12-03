
## [0.1.2] — 2026-12-02 — 🎨 Panel compositing fixes (Sashay 0.5.2 port)

### Added

- **Payload-bound per-app license keys** (Sashay 0.5.3 port): the signed
  payload names the app it unlocks — a Pose key no longer unlocks Stash.
  Wildcard and legacy keys stay fleet-wide; harness seam
  `LicenseManager.appIdentifierOverride`.

### Fixed

- **Popover renders light on first show at login** (ported from Sashay
  0.5.2). The panel's base relied on the popover's vibrancy material,
  which composites against an immature backdrop on login-time first
  shows — a flat light gray until the first click forced a re-composite.
  The content view now paints an opaque dark-resolved
  `underPageBackgroundColor` fill, so the panel is dark on any backdrop,
  key or not, first show or fiftieth.
- **Cards on light-mode Macs** (ported from Sashay 0.5.2). Layer
  backgrounds snapshot their fill at build time; unscoped `.cgColor`
  resolution followed the system appearance, so a light-mode Mac got
  light cards (and washed-out category/cycle dots) on the pinned-dark
  panel. Every layer-backed fill (popover cards, category dots, cycle
  dots, settings sidebar/cards/hairlines) now resolves through the pinned
  dark appearance (`darkCGColor`).

### Notes

- Two of Sashay 0.5.2's fixes don't apply to Tally and were not ported:
  the visible-Pro-gate work (Tally has no Pro-gated controls — the License
  pane presents tiers, nothing is gated) and the event-delivery settle
  (Tally only *measures* idle via `CGEventSource` — it never posts
  synthetic events).

## [0.1.1] — 2026-11-24 — 🧹 Lean popover, Reset, release rails

### Security

- **Sparkle appcast key rotated** — the shared EdDSA update-signing key was
  exposed in a repo's history; every app now verifies updates against a new
  public key. Installed builds need **one manual update** before
  auto-updates resume.
- **Licensing re-keyed** — new production Ed25519 public key in the shared
  License.swift (Tally's harnesses carry no credentials; the validation
  seam exists for the fleet's throwaway-fixture pattern).
  **Action required:** re-activate your founder/Pro key; old keys are
  rejected from this build on.

### Fixed

- **Popover crash-to-bloat regression** — panel grew to 754–1071pt
  (audit: REBUILD NEEDED). Settings and licensing bulk moved to the
  Settings window; the popover now shows only the live stuff: status,
  day strip, top categories, focus timer, end-of-session card. 344×418.
- **Lean popover law** — zero `NSSwitch`/`NSSlider` in the popover
  (brief items: switches → Settings; sliders → steppers in Focus pane);
  Sashay-pattern footer: Updates… / Settings… / Quit.
- **Edit menu** — ported Sashay's fix: `setupEditMenu()` lives inside
  `AppDelegate`, called from `applicationDidFinishLaunching`; the stray
  copy outside the class is gone (WIP paste residue).
- **PaneScrollView arrow-key forwarding** — restored from HEAD after
  the WIP diff dropped it: arrows drive sidebar nav, never pane
  scrolling.
- **Tally/Sparkle identity split** — `Frameworks/` self-hosted with
  `build.sh -F "$(pwd)/Frameworks"`, `.gitignore`d; build no longer
  borrows Sashay's copy. `compile_commands.json` added so SourceKit
  sees the real flags.
- **User WIP restored & committed** — the uncommitted
  activity-classification expansion (Safari/Chrome/Arc → Browsing,
  Figma → Design, built-in Writing rule, System Settings/Displays →
  Admin) now compiles, harness updated, committed as its own commit.

### Added

- **Settings: Reset** — General pane action row restores tracking,
  classification, and focus defaults (registered defaults, then
  controls refresh); `ActivityEngine.resetSettings()` and
  `FocusEngine.resetSettings()`.
- **Settings: restore-last-pane** — the sidebar remembers the pane
  you left (`settings.lastPane`).
- **Popover detach** — `popoverShouldDetach -> true` +
  `NSPopoverDelegate` (text fields share focus with the panel, the
  Sashay fix).
- **`tools/test-settings.swift`** — 16-check headless harness: panel
  size budget, no switches/sliders, distinct pause labels, last-pane
  persistence, stepper-not-slider, Reset round-trips, idempotency.
- **`tools/generate-appcast.sh`** — Sparkle EdDSA appcast generator
  (tally-appcast.xml, build-number versioning, portfolio-shared key).
- **AGENTS.md / RELEASE-CHECKLIST.md** — Tally-specific rules + the
  portfolio checklist pointer, real harness commands.

### Changed

- **Chassis copy** — "Launch at Login" → "Launch at login",
  "Settings ⌘," → "Settings…", buy buttons "Buy Pro…" →
  https://sashay.dev/#pricing, validation copy tells you *how* to fix
  ("Paste the full key from your purchase email"), settings window
  dropped `.miniaturizable`, scroller style overlay.
