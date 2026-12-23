# Star7ROM (UN1CA-exclusive) Settings — carrier UI

The upstream UN1CA `settings` overlay (baseline: OneROM settings-native, the same
A17 / One UI 9.x generation as the SGEZK1 donor), merged into `SecSettings` as a
**Star7ROM-branded** native-XML Settings hub.

Reachable from the Settings home tile ("Star7ROM Settings") and from the banner
in Software information.

## What ships in this pass

- **About**: removed. The top-page About category (ROM version / device
  codename) was dropped because the hardcoded `ro.star7rom.codename="OneUI9"`
  made it display a stale version. The build-time props
  (`ro.star7rom.version` = `V2.2-9.5-Beta3.5` on 9.5 Beta 3.5 builds) still exist for `getprop`.
- **System**: Developer-options entry (real toggle via
  `DevelopmentSettingsEnabler`), Multi-user.
- **UI settings**: custom device name, custom banner text, Vulkan renderer
  toggle, boot sound (backend: `unica/mods/bootsound`), fullscreen AOD.
- **Spoof settings**: IMEI / serial visibility toggles (masked in
  `SecDeviceInfoUtils`), hide developer status menu.
-   backup/restore, advanced reboot (normal / soft / recovery / download).
- Software-info banner, homepage tile and Settings-search registration.

## Phase 4: framework/services backends (armed)

Literal patches under `smali/` (applied by `apply_modules`) plus the
`Instrumentation` → `SamsungPropsHooks.init` hook in `customize.sh`:

- `framework.jar` — `SamsungPropsHooks` (`SemSystemProperties.get` hook) and
  `FloatingFeatureHooks`: PIF, keybox, HMA, gamesprops, live blur, launcher
  animation type; Google Photos unlimited storage.
- `services.jar` — disable secure screenshot, allow app downgrade, allow
  target-SDK bypass, disable screen-capture detection, disable ASKS.
- `MultiSoundSetting` — allow more than five apps in Multi Sound.

**S721B (`SGEZK1`) DEX headroom is ample** — no relocation needed. The AGENTS.md
record of `framework.jar` logical DEX 3 being sat at exactly 65,536 method_ids
holds for the *older* `S721BXXSCDZF3` donor; the `SGEZK1` base used here
measures ~55.7k methods in `smali_classes3` and ~10k+ headroom in every DEX
(verified 2026-11-27 via method counts).

All patches were authored against UN1CA's A17 donors. On S721B any hunk that
no longer matches exact context is **skipped** (policy `PATCH_DRIFT_POLICY=skip`,
the default) and recorded in `$OUT_DIR/skipped_patches.tsv`; the affected
artifact keeps its stock code. After a build, check that TSV — every line in
it is a backend that needs rebasing against SGEZK1.

## Mechanism

`customize.sh` decodes SecSettings, runs `prepare.py` (overlay merge,
isValidFragment `.registers 6` hook, IMEI/serial masking, battery gate,
homepage/banner XML inserts, manifest), then registers the
top-level key in SecSettingsIntelligence via `patch_search.py`.

Smali is rebranded at build time (`ro.onerom.*` → `ro.star7rom.*`,
"OneROM" → "Star7ROM", hardcoded donor codename → `TARGET_CODENAME`).

## Notes

- Rebuilds + re-signs `SecSettings.apk` (and SecSettingsIntelligence), so the
  usual signature / clean-flash consequence of the existing SecSettings mods
  applies.
- `unica/patches/signature` (InstallPackageHelper platform-certificate
  handling) is the paired services.jar piece and is already enabled.

Full reasoning: `docs/UN1CA_FEATURE_PORT_ANALYSIS.md` §"Re-confirmation".
