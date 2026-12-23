# Notice

This repository contains the `unica/` addon layer of Star7ROM, which is a modified fork of EternityROM built on the UN1CA build system. Authorship and licensing are kept explicit here; each module's `module.prop` also carries its own author credits.

## Star7ROM

Star7ROM adapts the UN1CA/EternityROM patch and module set to the Exynos9825 Galaxy Note10 family with a One UI 9.5 source. The additions include the One UI 9.5 patch variants, the China CSC work, the face-unlock, keybox and pif modules, the Knox removal (deknox) and Samsung Health (knoxpatch) ports, and the device-specific framework patches under `patches/`. The modifications are distributed under GPLv3, in line with upstream, and do not replace or relicense upstream copyright.

## Upstream

- **UN1CA** — © Salvo Giangreco and contributors. GPLv3.
  <https://github.com/salvogiangri/UN1CA>
- **EternityROM** — © Ocin4ever and contributors. GPLv3.
  <https://github.com/Ocin4ever/EternityROM>

## Third-party ports

- **OneROM** — © DaDevMikey and contributors. GPLv3.
  <https://github.com/DaDevMikey/OneROM>
  Pinned imports from its `seventeenqpr2` line (ledger in the main rom repo at
  `docs/oneroom-imports.tsv`): the `settings-unica` native settings overlay
  baseline, the `s26u95` source profile, the Chromium sandboxed-process
  fallback backport, the OneROM-style `statusbar_cutout` port and the wallpaper
  tilt effect.
- **facePort** — © Creeeeger.
  <https://github.com/Creeeeger/facePort>
  The `faceunlock` module follows the `Creeeeger/facePort` recipe. facePort
  carries no explicit license upstream, so its code is not vendored; the
  module only reuses the recipe approach and the stock Samsung face stack.

## Module credits

The per-module `module.prop` files list the original authors of each mod (e.g. deknox, keybox, pif and faceunlock carry upstream credits). Where a module was ported or extended for the One UI 9.5 base, the diff is part of Star7ROM's changes and stays under GPLv3.