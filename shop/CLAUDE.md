# Shop app

Stock and jobs tracker for Best Choice Garage Doors, shipped on the App Store as **Doorstock** (ASC 6791106082). Use the Doorstock name in listings and `BCGD` in code. Part of the `bcgd` repo since 2026-12-28; run everything below from `shop/`. There is no Doorstock site any more: support and privacy live in `support/` at the repo root.

- `src/ios`, `src/macos`: SwiftUI apps (xcodegen `project.yml`)
- `src/dashboard`: Vite + React web dashboard at bcgd-dashboard.jaybulb.com
- `metadata/`: canonical asc JSON. bcgd has two app-infos, so pass `--app-info 390b0de9-9a6f-4264-b5b4-725e4a44a1e8` on pulls
- `marketing/`: Instagram and Google ad work for the business. Ships nothing. Start at `marketing/README.md`

## Ship

- `asc workflow run ship-ios VERSION:x.y.z`
- iOS 1.0 is REJECTED under the 4.3(a) wave with appeals filed. Never resubmit into it. macOS 1.0 is live
- The QA and submit loop is handed off in `docs/LOOP-HANDOFF.md`. Read it before starting a tick
