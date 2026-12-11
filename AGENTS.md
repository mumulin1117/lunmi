# Lunmi development

- The main H5 source is `lunmi_h5/` and the login/registration H5 source is `SurgeTracerRooted/`. The iOS project is `LunmiBrafer/LunmiBrafer.xcodeproj`, scheme `LunmiBrafer`.
- The user requires all subsequent project changes to remain synchronized with the iOS project. After changing H5 source, assets, locales, configuration or build scripts, run `pnpm sync:ios` in `lunmi_h5/`, then `pnpm check:ios-sync`. Do not finish a task with stale bundled resources.
- `LunmiBrafer/LunmiBrafer/lunimcenter.bundledata` and `LunmiBrafer/LunmiBrafer/Lumni_ii/SurgeTracerRooted.bundledata` each package one H5 module (two compression layers, AES-256-GCM, encrypted embedded manifest). Keep separate manifests and plaintext generated H5 directories out of the iOS project. Edit H5 source rather than the generated packages. `build:h5` automatically syncs both. Xcode uses standard Copy Bundle Resources and the checked-in Info.plist; it must build and archive without an iOS `scripts/` directory, Node.js or H5 source. Keep development scripts under `lunmi_h5/scripts/`; never reintroduce external-script build phases. The package key is embedded in `ApogeeAwakenSpark.swift` (`RamblingHelix`); keep it paired with both packages and never print its key value.
- Use `pnpm watch:ios` during continuous H5 editing. This is a local file watcher, not a scheduled Codex automation.
- After native changes, build the `LunmiBrafer` scheme for an available iOS simulator. Do not introduce a second app name or recreate the project under another name.
- Keep existing English/Japanese switching, 18+ legal copy and `lunmi_user@gmail.com` consistent.
- Preserve the existing bridge message names. Treat messages as untrusted input; allow native actions only from the bundled main-frame origin. Never simulate successful Apple login, permission authorization, payment or server delivery.
- Backend API addresses, signing Team, production Bundle ID and payment verification require real configuration. Do not invent credentials or server contracts.
- Apply `.cursor/rules/ios-sync.mdc` for the synchronization workflow.
