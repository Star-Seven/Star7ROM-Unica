# Changelog

> Repo: <https://github.com/Star-Seven/Star7ROM-Unica>
> Hobby project, worked on in spare time and not deeply researched or tuned —
> use at your own risk.

## V2.2-9.5-Beta3.5

Build on the S948BXXU7ZZLF donor (was ZZLC). Verified on d2xks; the other
models (d1 / d1xks / d2s / d2x) share the same system image but are untested —
flash at your own risk.

### New

- Face unlock: legacy-HIDL auth routed through AOSP; fixes for system_server
  soft-reboot, black preview, high-memory watchdog, null daemon/token paths;
  preEnroll bound; enrollment-limit clamp.
- Privacy Display entry removed from Settings → Display (unsupported on note10).
- UN1CA Settings: IMEI/serial masking hardened for the ZZLF donor; dead toggles removed.
- Bixby side-key remap removed.
- Wallpaper tilt applies to every model; saiv_lsi model trees for the AI engine.
- Audio HAL 6.0 with A2DP offload disabled; tethering and Chromium sandbox
  backports; module and patch refreshers.

### Working on d2xks

- Samsung Health and wireless charging.

### Known issues

- Samsung Pay / Wallet unsupported; Play Integrity fails; camera AI / Gallery OCR
  can be unstable; 60 Hz panel; d1 / d1xks / d2s / d2x untested.