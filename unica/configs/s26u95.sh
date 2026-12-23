#
# Copyright (C) 2026 Star7ROM contributors
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

# One UI 9.5 (Android 17 QPR2) source profile for the Note10 lineup.
#
# Ported from DaDevMikey/OneROM seventeenqpr2 (unica/configs/s26u_95_native.sh,
# donor SM-S948B / S948BXXU6ZZKN / m3q). That tree is an Exynos 9820 build for
# the S10, so every value below is either donor-intrinsic (and therefore copied
# verbatim) or a *source-side seed* that scripts/internal/update_source_metadata.sh
# overwrites from the extracted firmware tree. The target-side overrides that
# actually drive the Note10 port live in target/<codename>/config.sh and in
# unica/patches/product_feature/s26u95/, never here.
#
# SOURCE_METADATA_AUTODETECT is on for the same reason it is on in essi85.sh:
# the seeds below bootstrap the build, then the extracted donor refreshes the
# flags it can derive reliably. Keep the seeds honest or a mis-detection will
# silently survive.
SOURCE_METADATA_AUTODETECT=true
SOURCE_CODENAME="m3q"
SOURCE_FIRMWARE="SM-S948B/OXM/S948BXXU7ZZLF"
# The Note10 vendor still has hundreds of native ELF32 HAL objects, and an A17
# system cannot supply AArch32. Keep the same last-32-bit-capable (A16) Samsung
# firmware pin essi85.sh uses so _desixtification grafts the 32-bit layer in
# instead of swapping the runtime/i18n APEXes whole. Do not follow the donor
# across a generation bump.
MULTILIB_FIRMWARE="SM-S711B/EUX/355195301615976"
SOURCE_EXTRA_FIRMWARES=("$MULTILIB_FIRMWARE")
MULTILIB_BUILD_MARKER="S711BXXSKGZK1/S711BOXMKGZK1/S711BXXSKGZJ1"
MULTILIB_BUILD_API="36"
# Android API level / release the 9.5 donor must report. Unlike SOURCE_API_LEVEL
# below (read back from the extracted tree, so validating against it would be
# circular) these are real pins: a donor that is not A17/QPR2 must fail here.
# Samsung version strings are <PDA>/<CSC PDA>/<PDA>, three fields. This is the
# value extract_fw.sh writes to .extracted and the one the validator compares
# against with string equality, so a four-field form here can never match.
SOURCE_BUILD_MARKER="S948BXXU7ZZLF/S948BOXM7ZZLF/S948BXXU7ZZLF"
SOURCE_BUILD_API="37"
SOURCE_BUILD_RELEASE="17"
SOURCE_API_LEVEL=37
SOURCE_PRODUCT_FIRST_API_LEVEL=34
SOURCE_VNDK_VERSION="34"
SOURCE_HAS_SYSTEM_EXT=true
SOURCE_SUPER_GROUP_NAME="group_basic"

# SEC Product Feature seed values for SM-S948B (Galaxy S26 Ultra).
SOURCE_AUTO_BRIGHTNESS_TYPE="5"
SOURCE_DVFS_CONFIG_NAME="dvfs_policy_default"
# SLSI, same as the d2x target, so patches/nfc is a no-op. The earlier NXP
# value was a guess: it sent the build into the NXP->SLSI branch, which grafts
# SLSI blobs from prebuilts/samsung/e2sxxx, and that tree lost its NFC blobs in
# f210dbb2. Nothing in the 9.5 donor backs NXP either - there is no
# libnfc_nxpsn_jni.so in the collected tree, which is why the delete step in
# patches/nfc reported "File not found" before the add step failed the build.
SOURCE_NFC_CHIP_VENDOR="SLSI"
SOURCE_FP_SENSOR_CONFIG="google_touch_display_ultrasonic"
SOURCE_HAS_MASS_CAMERA_APP=true
SOURCE_HAS_QHD_DISPLAY=true
SOURCE_HFR_MODE="2"
SOURCE_HFR_SUPPORTED_REFRESH_RATE="60,120"
SOURCE_HFR_DEFAULT_REFRESH_RATE="120"
SOURCE_DISPLAY_CUTOUT_TYPE="center"
SOURCE_HFR_SEAMLESS_BRT="89,91"
SOURCE_HFR_SEAMLESS_LUX="260,2500"
SOURCE_IS_ESIM_SUPPORTED=true
SOURCE_HAS_HW_MDNIE=false
SOURCE_MDNIE_SUPPORTED_MODES="37905"
SOURCE_MDNIE_WEAKNESS_SOLUTION_FUNCTION="0"
# The S26 Ultra radio is Wi-Fi 7 / 6GHz / DualAP capable; the Note10 is not.
# These stay at the donor's true values because product_feature compares source
# against target to decide which downgrade patches to apply. Flipping them to
# the Note10's capabilities here would skip every one of those patches.
SOURCE_SUPPORT_WIFI_7=true
SOURCE_SUPPORT_HOTSPOT_DUALAP=true
SOURCE_SUPPORT_HOTSPOT_WPA3=true
SOURCE_SUPPORT_HOTSPOT_6GHZ=true
SOURCE_SUPPORT_HOTSPOT_WIFI_6=true
SOURCE_SUPPORT_HOTSPOT_ENHANCED_OPEN=true
SOURCE_AUDIO_SUPPORT_ACH_RINGTONE=false
SOURCE_AUDIO_SUPPORT_VIRTUAL_VIBRATION=true
