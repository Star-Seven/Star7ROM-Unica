<p align="center">
  <a href="https://github.com/Star-Seven/Star7ROM-Unica/blob/Star7ROM/LICENSE"><img loading="lazy" src="https://img.shields.io/github/license/Star-Seven/Star7ROM-Unica?style=for-the-badge&logo=github"/></a>
  <a href="https://github.com/Star-Seven/Star7ROM-Unica/commits/Star7ROM"><img loading="lazy" src="https://img.shields.io/github/last-commit/Star-Seven/Star7ROM-Unica/Star7ROM?style=for-the-badge"/></a>
  <a href="https://github.com/Star-Seven/Star7ROM-Unica/stargazers"><img loading="lazy" src="https://img.shields.io/github/stars/Star-Seven/Star7ROM-Unica?style=for-the-badge"/></a>
</p>

<p align="center">The <code>unica/</code> addon layer of Star7ROM — patches and modules applied on top of the stock Samsung One UI 9.5 firmware for the Exynos9825 Galaxy Note10 series.</p>

# What is this?

Star7ROM is a custom firmware for the Samsung Galaxy Note10 family built on the UN1CA build system. Everything in this repository is the part of Star7ROM that runs on top of a stock firmware dump: the `unica/` tree of patches and modules, as used by the current One UI 9.5 Beta3 builds.

It is released separately from the ROM build system on purpose. The patches and modules here are dropped into a Star7ROM build tree at `unica/` and are applied by `apply_modules.sh` after the firmware is extracted and debloated.

# Layout

- `configs/` — per-firmware source profiles (system image selection, build constants).
- `patches/` — framework and app patches, grouped by subsystem:
  `_desixtification`, `adb`, `bt-lib-patch`, `debloat`, `dvfs`,
  `floating_feature`, `graphics-libgui`, `graphics-libui`,
  `graphics-libui-usage`, `miscs`, `nfc`, `proca`, `product_feature`,
  `qpr2_compat`, `rro`, `saiv`, `selinux`, `signature`, `spen`,
  `stock_blobs`, `vndk`.
- `mods/` — self-contained modules (toggles, csc work, removals, ports):
  `applock`, `audio_fx`, `batteryreg`, `blocklist`, `bootlog`, `bootlogo`,
  `bootsound`, `china-apks`, `china-ff`, `csc`, `csc-chc`, `daagent`,
  `debug`, `deknox`, `devextras`, `eureka`, `faceunlock`, `gamesprops`,
  `hma`, `keybox`, `knoxpatch`, `monotype`, `multiuser`, `nolockdown`,
  `paradigm`, `pif`, `pinconfirm`, `preload`, `reboothelper`, `rezetprop`,
  `settings`, `settings-unica`, `sounds`, `systemui-res`, `themecenter`,
  `tweaks`, `vulkan`, `wallpaper`.
- `debloat.sh` — the stock-firmware debloat list.

Patches under a `oneui95/` subdirectory are One UI 9.5 variants; the build picks the variant that matches the selected source profile and retires the others.

# Supported devices

- Note 10: d1 (SM-N970F)
- Note 10 5G: d1xks (SM-N971N)
- Note 10+: d2s (SM-N975F)
- Note 10+ 5G: d2x (SM-N976B), d2xks (SM-N976N)

# Build

This tree is not standalone. It expects a Star7ROM (UN1CA) build environment with the usual `$SRC_DIR`, `$WORK_DIR`, `$FW_DIR`, `$APKTOOL_DIR` and the `apply_modules.sh` runner, plus the small set of internal helper scripts under `scripts/internal/` that a few patch modules call. Within such a tree the modules work as shipped.

# Credits

- UN1CA build system — Salvo Giangreco and contributors, GPLv3.
- EternityROM — Ocin4ever and contributors, GPLv3.
- OneROM — DaDevMikey and contributors, GPLv3. Base of the `settings-unica` overlay and the `s26u95` source profile; see `NOTICE.md`.
- facePort — Creeeeger. Recipe followed by the `faceunlock` module; see `NOTICE.md`.
- Star7ROM — device port, One UI 9.5 adaptation and the following additions. See `NOTICE.md` and each `module.prop` for full per-module credits.

The `unica/` tree is GPLv3, as is everything upstream it was derived from. Original copyright headers are preserved in place.