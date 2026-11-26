# Release Checklist — Tally

Every app change ships with ALL of these. No exceptions. The portfolio
checklist (`/Users/cjazinski/Sashay/RELEASE-CHECKLIST.md`) applies in full;
this file lists what is Tally-specific. Agent sessions stop at "commit" —
build, notarize, appcast, push and release are the release fleet's.

## App

- [ ] Typecheck clean:
      `swiftc -typecheck -parse-as-library -D SKIP_APP_MAIN -F "$(pwd)/Frameworks" \
            Tally.swift ActivityEngine.swift FocusEngine.swift License.swift`
- [ ] Both harnesses pass (exit 0, quote the tails in the commit/PR):
      `swiftc -parse-as-library -O -F "$(pwd)/Frameworks" \
            -Xlinker -rpath -Xlinker "@executable_path/../Frameworks" \
            -framework AppKit -framework CoreGraphics -framework ApplicationServices \
            -o build/enginetest ActivityEngine.swift FocusEngine.swift tools/test-engine.swift \
            && ./build/enginetest`
      `swiftc -parse-as-library -D SKIP_APP_MAIN -F "$(pwd)/Frameworks" \
            -Xlinker -rpath -Xlinker "@executable_path/../Frameworks" \
            -framework AppKit -framework Sparkle \
            -o build/settingstest Tally.swift ActivityEngine.swift FocusEngine.swift \
               License.swift tools/test-settings.swift \
            && ./build/settingstest`
      The second one prints the measured `preferredContentSize` — the panel
      must be ≤ 460pt tall (currently 344×418).
- [ ] `./build.sh` — clean compile + Developer ID sign + seal verify
      (self-hosted `Frameworks/Sparkle.framework`, gitignored)
- [ ] `./tools/notarize.sh` — Apple accepts, staple validates,
      `build/Tally-X.Y.Z.zip` emitted
- [ ] `./tools/generate-appcast.sh` → `tally-appcast.xml`; copy it to the
      sashay.dev repo (feed URL in Info.plist is
      `https://sashay.dev/tally-appcast.xml`)
- [ ] Version bumped in all 4 places: `Tally.swift` header comment,
      `Theme.version`, `build.sh` VERSION + CFBundleVersion, and a
      `CHANGELOG.md` entry
- [ ] Commit + push + tag vX.Y.Z + GitHub release (attach the notarized zip)

## Website (sashay.dev)

- [ ] `download/Tally-X.Y.Z.zip` added, `tally-appcast.xml` replaced,
      Cloudflare purged
- [ ] Verify: `curl -sI https://sashay.dev/tally-appcast.xml` returns 200

## Panel render (for human eyeballs)

- [ ] Open the popover from the menu-bar item; confirm: no switches or
      sliders, footer reads Updates… / Settings… / Quit, "Pause tracking"
      is distinct from the timer's "Pause", height under ~460pt
- [ ] Settings window: sidebar remembers the last pane; General → Reset
      restores focus 25/5/15/every 4 and default rules; Focus pane uses
      steppers
