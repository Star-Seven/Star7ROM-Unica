# Notice

This repository contains the `unica/` addon layer of Star7ROM, which is a modified fork of EternityROM built on the UN1CA build system. Authorship and licensing are kept explicit here; each module's `module.prop` also carries its own author credits.

## Star7ROM

Star7ROM adapts the UN1CA/EternityROM patch and module set to the Exynos9825 Galaxy Note10 family with a One UI 9.5 source. The additions include the One UI 9.5 patch variants, the China CSC work, the face-unlock, keybox and pif modules, the Knox removal (deknox) and Samsung Health (knoxpatch) ports, and the device-specific framework patches under `patches/`. The modifications are distributed under GPLv3, in line with upstream, and do not replace or relicense upstream copyright.

## Upstream

- **UN1CA** — © Salvo Giangreco and contributors. GPLv3.
  <https://github.com/salvogiangri/UN1CA>
- **EternityROM** — © Ocin4ever and contributors. GPLv3.
  <https://github.com/Ocin4ever/EternityROM>

## Module credits

The per-module `module.prop` files list the original authors of each mod (e.g. deknox, keybox, pif and faceunlock carry upstream credits). Where a module was ported or extended for the One UI 9.5 base, the diff is part of Star7ROM's changes and stays under GPLv3.