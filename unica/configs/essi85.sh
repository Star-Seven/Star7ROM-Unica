#
# Copyright (C) 2026 EternityROM contributors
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

# EternityROM source configuration for Exynos devices (essi85)
#
# Galaxy S24 FE One UI 9.0 source. The build keeps these values as a
# bootstrap seed, then scripts/internal/update_source_metadata.sh refreshes
# build-critical source metadata from the extracted firmware tree.
SOURCE_METADATA_AUTODETECT=true
SOURCE_CODENAME="r12s"
SOURCE_FIRMWARE="SM-S721B/EUX/351273090276500"
# S24 FE is arm64-only, while the Note10+ vendor still has hundreds of
# native ELF32 HAL objects. Keep an Android 16 multilib Samsung firmware as a
# local extraction input instead of committing its proprietary blobs.
# It must stay on the last 32-bit-capable release (A16 / API 36): an A17 system
# cannot supply AArch32, so this pin deliberately does not follow the donor.
MULTILIB_FIRMWARE="SM-S711B/EUX/355195301615976"
SOURCE_EXTRA_FIRMWARES=("$MULTILIB_FIRMWARE")
# Exact PDA/CSC/CP triple each extracted tree must report in its .extracted
# marker. These are the pins that move on a firmware bump; the spec above only
# carries model/CSC/IMEI (FUS auth), so it stays put across a generation bump.
# make_rom.sh forwards these to the validators as --expected-* flags.
SOURCE_BUILD_MARKER="S721BXXUEEZIF/S721BOXMEEZIF/S721BXXUEEZIF"
MULTILIB_BUILD_MARKER="S711BXXSKGZK1/S711BOXMKGZK1/S711BXXSKGZJ1"
# Android API level / release the donor must report. This is a real pin, not the
# autodetected SOURCE_API_LEVEL below: that one is read back *from* the extracted
# donor tree (update_source_metadata.sh), so validating against it would be
# circular and could never fail. Bump these together with SOURCE_BUILD_MARKER.
# The multilib candidate is deliberately excluded: it must stay on the last
# 32-bit-capable release (A16 / API 36), so its expectation stays in the
# validator.
SOURCE_BUILD_API="37"
SOURCE_BUILD_RELEASE="17"
# The API level the multilib (32-bit source) tree must report. Pinned to the
# last 32-bit-capable release, so it deliberately does NOT follow
# SOURCE_BUILD_API: when the donor moves to A17 this stays 36. The two being
# equal means "same generation" and the build may swap the runtime/i18n APEXes
# whole; when they differ the build grafts only the 32-bit layer instead, so
# this pin also selects the graft strategy in `_desixtification`.
MULTILIB_BUILD_API="36"
SOURCE_API_LEVEL=37
SOURCE_PRODUCT_FIRST_API_LEVEL=34
SOURCE_VNDK_VERSION="34"
SOURCE_HAS_SYSTEM_EXT=false
SOURCE_SUPER_GROUP_NAME="group_basic"

# SEC Product Feature seed values for SM-S721B. Auto-detection updates the
# flags it can derive reliably from extracted floating features and files.
SOURCE_AUTO_BRIGHTNESS_TYPE="5"
SOURCE_DVFS_CONFIG_NAME="dvfs_policy_default"
SOURCE_DVFSAPP_CONFIG_DVFS_POLICY_FILENAME="dvfs_policy_default"
SOURCE_NFC_CHIP_VENDOR="SLSI"
SOURCE_FP_SENSOR_CONFIG="google_touch_display_optical,settings=3,aod_transition_animation"
SOURCE_HAS_MASS_CAMERA_APP=true
SOURCE_HAS_QHD_DISPLAY=false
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
SOURCE_SUPPORT_WIFI_7=false
SOURCE_SUPPORT_HOTSPOT_DUALAP=true
SOURCE_SUPPORT_HOTSPOT_WPA3=true
SOURCE_SUPPORT_HOTSPOT_6GHZ=true
SOURCE_SUPPORT_HOTSPOT_WIFI_6=true
SOURCE_SUPPORT_HOTSPOT_ENHANCED_OPEN=true
SOURCE_AUDIO_SUPPORT_ACH_RINGTONE=false
SOURCE_AUDIO_SUPPORT_VIRTUAL_VIBRATION=true
