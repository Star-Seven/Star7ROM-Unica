#!/usr/bin/env python3
"""Star7ROM UN1CA-exclusive Settings UI: merge the io.mesalabs.unica.* overlay
and hook points into a decoded SecSettings tree.

Adapted from OneROM settings-native `prepare.py` and re-targeted at the SGEZK1
(A17 / One UI 9.x) SecSettings used by Star7ROM. Branding is applied here at
build time so the committed overlay stays upstream-shaped.

Usage: prepare.py <assets-dir> <decoded-SecSettings-dir> [target-codename]
"""
from copy import deepcopy
from pathlib import Path
import re
import shutil
import sys
import xml.etree.ElementTree as ET


ANDROID = "{http://schemas.android.com/apk/res/android}"
SETTINGS = "{http://schemas.android.com/apk/res-auto}"
ET.register_namespace("android", ANDROID[1:-1])
ET.register_namespace("settings", SETTINGS[1:-1])

# Stock Samsung files in the overlay that must be merged (never overwritten):
# they are donor-specific and would clobber Star7ROM's own edits.
MERGE_ONLY = {
    "res/xml/sec_software_info_settings.xml",
}


def write_xml(root, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(root).write(path, encoding="utf-8", xml_declaration=True)


def rebrand(source, codename):
    for old, new in (
        ('"OneROM 9.0.1.0"', '"Star7ROM V2.0"'),
        ('"OneROM Delta 9.0"', '"Star7ROM V2.0"'),
        ('"OneROM 9.0"', '"Star7ROM 9.0"'),
        ('"OneROM 8.5"', '"Star7ROM 9.0"'),
        ('"OneROM 8.0"', '"Star7ROM 9.0"'),
        ('"OneROM Beta Software"', '"Star7ROM Beta"'),
        ('"OneROM settings restored"', '"Star7ROM settings restored"'),
        ('"OneROM changelog"', '"Star7ROM changelog"'),
        ('"OneROM Settings"', '"Star7ROM Settings"'),
        ('"OneROM 9.0 settings"', '"Star7ROM Settings"'),
        ('"OneROM 9.0 Information"', '"Star7ROM Information"'),
        ('"OneROM 9.0 Features"', '"Star7ROM Features"'),
        ("OneROMBixbyKey", "Star7ROMBixbyKey"),
        ("ro.onerom.", "ro.star7rom."),
        ("Welcome to OneROM 9.0 for Samsung Galaxy S10 (beyond1lte).",
         f"Welcome to Star7ROM 9.0 for Galaxy Note10 series ({codename})."),
        ("Initial One UI 9 Android 17 port for Galaxy S10 (beyond1lte).",
         f"One UI 9 Android 17 port for Galaxy Note10 series ({codename})."),
        ("beyond1lte", codename),
        ("OneRomGuideFragment.java", "Star7ROMGuideFragment.java"),
        # Residual brand references: backup folder / message strings and the
        # OneROMSettings / OneROMChangelog shared-preference identifiers.
        ("OneROM", "Star7ROM"),
        # Upstream donor's own version labels must never surface on a 9.0 tree.
        ("One UI 9.5", "One UI 9"),
    ):
        source = source.replace(old, new)
    return source


def prepare(module, decoded, codename):
    assets = module / "SecSettings.apk"
    package_root = decoded / "smali_classes4" / "io" / "mesalabs"
    if package_root.exists():
        shutil.rmtree(package_root)

    # 1. RESOURCES: merge values* add-only; copy everything else except
    #    stock files that must not overwrite the build's own versions.
    for source in (assets / "res").rglob("*"):
        if not source.is_file():
            continue
        relative = source.relative_to(assets)
        if relative.as_posix() in MERGE_ONLY:
            continue
        destination = decoded / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        if relative.parts[1].startswith("values") and source.suffix == ".xml":
            target = ET.parse(destination).getroot() if destination.exists() else ET.Element("resources")
            keys = {(item.tag, item.get("name")) for item in target}
            for item in ET.parse(source).getroot():
                if (item.tag, item.get("name")) not in keys:
                    target.append(deepcopy(item))
                    keys.add((item.tag, item.get("name")))
            write_xml(target, destination)
        else:
            shutil.copy2(source, destination)

    # 2. SMALI: copy the io/mesalabs tree and the Settings$Unica stub activities
    #    into the decoded tree (Star7ROM's SecSettings ships 4 dexes).
    shutil.copytree(assets / "smali_classes4", decoded / "smali_classes4",
                    dirs_exist_ok=True)

    # 3. Branding: OneROM/ro.onerom.* -> Star7ROM/ro.star7rom.*
    for path in (decoded / "smali_classes4" / "io").rglob("*.smali"):
        path.write_text(rebrand(path.read_text(), codename))

    # 4. Banner default + delta strings (all locales)
    for strings_path in decoded.glob("res/values*/strings.xml"):
        try:
            strings = ET.parse(strings_path).getroot()
            modified = False
            for item in strings:
                if item.get("name") in ("onerom_banner_default", "star7rom_banner_default"):
                    item.text = "Star7ROM V2.0"
                    modified = True
            if modified:
                write_xml(strings, strings_path)
        except Exception:
            pass

    # 6. Settings home: insert the top-level Star7ROM entry.
    homepage_path = decoded / "res/xml/sec_top_level_settings.xml"
    if homepage_path.exists():
        homepage = ET.parse(homepage_path).getroot()
        if not any(item.get(ANDROID + "key") == "top_level_unica" for item in homepage):
            homepage.append(ET.Element("com.android.settings.widget.HomepagePreference", {
                ANDROID + "icon": "@drawable/sec_ic_settings_unica",
                ANDROID + "title": "@string/unica_settings_title",
                ANDROID + "key": "top_level_unica",
                ANDROID + "summary": "@string/summary_placeholder",
                ANDROID + "order": "-39999",
                ANDROID + "fragment": "io.mesalabs.unica.settings.UnicaSettingsFragment",
                SETTINGS + "controller": "io.mesalabs.unica.settings.TopLevelUnicaSettingsPreferenceController",
                SETTINGS + "highlightableMenuKey": "@string/menu_key_unica_top_settings",
                SETTINGS + "keywords": "@string/keywords_unica_settings",
            }))
            write_xml(homepage, homepage_path)

    # 7. Software info: prepend the Star7ROM banner (tapping it opens the UI).
    software_xml_path = decoded / "res/xml/sec_software_info_settings.xml"
    if software_xml_path.exists():
        software = ET.parse(software_xml_path).getroot()
        # Star7ROM's own settings module already adds the ROM logo to this
        # page (layout/logo, key="rom_logo"). Only inject our banner when no
        # logo is present, so the page never stacks two logos.
        has_logo = any(item.get(ANDROID + "key") in ("rom_logo", "star7rom_software_banner", "onerom_software_banner") for item in software)
        if not has_logo:
            banner = ET.Element("com.android.settingslib.widget.LayoutPreference", {
                ANDROID + "layout": "@layout/star7rom_software_banner",
                ANDROID + "selectable": "true",
                ANDROID + "key": "star7rom_software_banner",
                ANDROID + "order": "-999",
                ANDROID + "fragment": "io.mesalabs.unica.settings.UnicaSettingsFragment",
                SETTINGS + "controller": "io.mesalabs.unica.settings.SoftwareInfoBannerPreferenceController",
                SETTINGS + "searchable": "false",
            })
            software.insert(0, banner)
            write_xml(software, software_xml_path)

    # 8. Wire the UN1CA search indexes into the SecSettings search provider.
    #    OneROM ships this as a patch on the donor's
    #    SearchFeatureProviderImpl$$ExternalSyntheticLambda0; SGEZK1's file ends
    #    the resources builder with a trailing "return-object p0". The One UI
    #    9.5 donor keeps that class in the main dex and its builder returns p0
    #    mid-method (a "Spa environment" rollback path follows), so anchor on the
    #    last "return-object p0" and slot the hook right before it either way.
    search_lambda = None
    for search_dir in ("smali", "smali_classes2"):
        search_lambda = next(decoded.glob(
            f"{search_dir}/com/android/settings/search/"
            "SearchFeatureProviderImpl$$ExternalSyntheticLambda0.smali"), None)
        if search_lambda is not None:
            break
    if search_lambda is not None:
        source = search_lambda.read_text()
        if "addUnicaIndexes" not in source:
            idx = source.rfind("\n    return-object p0")
            if idx != -1:
                inject = ("\n    invoke-static {p0}, "
                          "Lio/mesalabs/unica/search/UnicaSearchIndexableResources;"
                          "->addUnicaIndexes("
                          "Lcom/android/settingslib/search/SearchIndexableResourcesBase;)V")
                source = source[:idx] + inject + source[idx:]
                search_lambda.write_text(source)

    # 9. Battery regulatory: force-available.
    for path in decoded.glob("smali*/com/samsung/android/settings/deviceinfo/batteryinfo/BatteryInfoUtils.smali"):
        source = path.read_text()
        pat = r"(\.method public static isAvailableBatteryRegulatory\(Landroid/content/Context;\)Z\n)(.*?)(\.end method)"
        rep = r"\1    .locals 1\n    const/4 v0, 0x1\n    return v0\n\3"
        source = re.sub(pat, rep, source, flags=re.S)
        path.write_text(source)

    # 10. SettingsActivity: validate io.mesalabs.unica.settings.* fragments.
    #    SGEZK1's method uses `.registers 6`; the One UI 9.5 donor uses
    #    `.locals 3`. The injected block only needs v0/v1, so either works.
    activity_path = decoded / "smali/com/android/settings/SettingsActivity.smali"
    if activity_path.exists():
        source = activity_path.read_text()
        if ":onerom_native_fragment" not in source:
            checks = (
                '\n    if-eqz p1, :onerom_standard_fragment\n'
                '    const-string v0, "io.mesalabs.unica.settings."\n'
                "    invoke-virtual {p1, v0}, Ljava/lang/String;->startsWith(Ljava/lang/String;)Z\n"
                "    move-result v0\n"
                "    if-eqz v0, :onerom_native_fragment\n"
                "    goto :onerom_standard_fragment\n"
                "    :onerom_native_fragment\n"
                "    const/4 v0, 0x1\n"
                "    return v0\n"
                "    :onerom_standard_fragment\n"
            )
            method_decl = ".method public isValidFragment(Ljava/lang/String;)Z"
            for anchor in (
                method_decl + "\n    .registers 6",
                method_decl + "\n    .locals 3",
            ):
                if anchor in source:
                    source = source.replace(anchor, anchor + checks, 1)
                    break
            activity_path.write_text(source)

    # 11. IMEI / serial privacy masking in SecDeviceInfoUtils.
    #    A17 declares getImei(Context;IZ); the One UI 9.5 donor drops the Z flag.
    utils_path = decoded / "smali_classes3/com/samsung/android/settings/deviceinfo/SecDeviceInfoUtils.smali"
    if utils_path.exists():
        source = utils_path.read_text()
        for identity, signature in (
            ("imei", "getImei(Landroid/content/Context;IZ)Ljava/lang/String;"),
            ("imei", "getImei(Landroid/content/Context;I)Ljava/lang/String;"),
            ("serial", "getSerialNumber(Landroid/content/Context;)Ljava/lang/String;"),
        ):
            if f":star7rom_show_{identity}" in source:
                continue
            # SGEZK1 declares these with .registers (locals are derived from the
            # signature); 3+ locals are required by the injected block.
            pattern = rf"(\.method public static {re.escape(signature)}\n    \.(?:registers|locals) )(\d+)"
            def inject(match):
                return match.group(1) + str(max(4, int(match.group(2)))) + f'''

    if-eqz p0, :star7rom_show_{identity}
    invoke-virtual {{p0}}, Landroid/content/Context;->getContentResolver()Landroid/content/ContentResolver;
    move-result-object v0
    const-string v1, "star7rom_show_{identity}"
    const/4 v2, 0x1
    invoke-static {{v0, v1, v2}}, Landroid/provider/Settings$System;->getInt(Landroid/content/ContentResolver;Ljava/lang/String;I)I
    move-result v0
    if-nez v0, :star7rom_show_{identity}
    const-string v0, "********"
    return-object v0
    :star7rom_show_{identity}'''
            source, count = re.subn(pattern, inject, source)
            if count != 1:
                print(f"[Star7ROM] warning: privacy masking hook skipped for {identity} ({count} matches)")
        utils_path.write_text(source)

    # 12. Manifest: register the Bixby key action activity.
    manifest_path = decoded / "AndroidManifest.xml"
    if manifest_path.exists():
        manifest = ET.parse(manifest_path).getroot()
        application = manifest.find("application")
        activity = "io.mesalabs.unica.BixbyKeyActionActivity"
        if not any(item.get(ANDROID + "name") == activity for item in application.findall("activity")):
            ET.SubElement(application, "activity", {
                ANDROID + "name": activity, ANDROID + "exported": "false",
                ANDROID + "excludeFromRecents": "true", ANDROID + "noHistory": "true",
                ANDROID + "taskAffinity": "", ANDROID + "showWhenLocked": "true",
                ANDROID + "theme": "@android:style/Theme.Translucent.NoTitleBar",
            })
        write_xml(manifest, manifest_path)


if __name__ == "__main__":
    codename = sys.argv[3] if len(sys.argv) > 3 else "d2xks"
    prepare(Path(sys.argv[1]), Path(sys.argv[2]), codename)