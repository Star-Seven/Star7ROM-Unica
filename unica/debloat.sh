#
# Copyright (C) 2023 Salvo Giangreco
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

# UN1CA debloat list
# - Add entries inside the specific partition containing that file (<PARTITION>_DEBLOAT+="")
# - DO NOT add the partition name at the start of any entry (eg. "/system/dpolicy_system")
# - DO NOT add a slash at the start of any entry (eg. "/dpolicy_system")

# Samsung Defex policy
SYSTEM_DEBLOAT+="
dpolicy_system
"
VENDOR_DEBLOAT+="
etc/dpolicy
"

# Samsung SIM Unlock
SYSTEM_DEBLOAT+="
system/bin/ssud
system/etc/init/ssu_r12sxxx.rc
system/etc/init/ssu.rc
system/etc/permissions/privapp-permissions-com.samsung.ssu.xml
system/etc/sysconfig/samsungsimunlock.xml
system/lib64/android.security.securekeygeneration-ndk.so
system/lib64/libssu_keystore2.so
system/lib64/vendor.samsung.hardware.security.ssu-V1-ndk.so
system/priv-app/SsuService
"

# Recovery restoration script
VENDOR_DEBLOAT+="
bin/install-recovery.sh
etc/init/vendor_flash_recovery.rc
recovery-from-boot.p
"

# Apps debloat
PRODUCT_DEBLOAT+="
app/Chrome64
app/Duo
app/Maps
app/YouTube
overlay/GmsConfigOverlaySearchSelector.apk
priv-app/FamilyLinkParentalControls
priv-app/SearchSelector
"

# Keep the donor Gmail package in the d2s Star7ROM profile. Other targets keep
# the upstream debloat policy; no live download or APK re-signing is needed.
if [[ "$TARGET_CODENAME" != "d2s" || "$TARGET_SINGLE_SYSTEM_IMAGE" != "essi85" ]]; then
    PRODUCT_DEBLOAT+="
app/Gmail2
"
fi

# The One UI 9.5 donor ships its Google apps under different paths than the 9.0
# donor (Chrome lost its 64-bit suffix, and speech recognition moved out of the
# Search app). Match the 9.5 layout so the same policy still applies.
if [[ "${DONOR_SYSTEM_IMAGE:-$TARGET_SINGLE_SYSTEM_IMAGE}" == "s26u95" ]]; then
    PRODUCT_DEBLOAT+="
app/Chrome
app/SpeechRecognitionAndSynthesisFromGoogle
"
fi

SYSTEM_DEBLOAT+="
system/app/Fast
system/app/FBAppManager_NS
system/app/KidsHome_Installer
system/app/PlayAutoInstallConfig
system/app/Rampart
system/app/SamsungPassAutofill_v1
system/app/SamsungTTSVoice_ar_AE_m00
system/app/SamsungTTSVoice_de_DE_f00
system/app/SamsungTTSVoice_en_GB_f00
system/app/SamsungTTSVoice_en_US_l03
system/app/SamsungTTSVoice_en_US_l03_ICLM
system/app/SamsungTTSVoice_es_ES_f00
system/app/SamsungTTSVoice_es_MX_f00
# The One UI 9.5 / QPR2 donor renamed the TTS language packs with an _ICLM
# suffix (e.g. SamsungTTSVoice_es_MX_f00 -> SamsungTTSVoice_es_MX_f00_ICLM),
# so the legacy names silently fail to match on the 9.5 profile. Keep both so
# the 9.0 (essi85) donor still removes them by the old name.
system/app/SamsungTTSVoice_es_MX_f00_ICLM
system/app/SamsungTTSVoice_es_US_f00
system/app/SamsungTTSVoice_fr_FR_f00
system/app/SamsungTTSVoice_hi_IN_f00
system/app/SamsungTTSVoice_hi_IN_f00_ICLM
system/app/SamsungTTSVoice_id_ID_f00
system/app/SamsungTTSVoice_id_ID_f00_ICLM
system/app/SamsungTTSVoice_it_IT_f00
system/app/SamsungTTSVoice_pl_PL_f00
system/app/SamsungTTSVoice_pl_PL_f00_ICLM
system/app/SamsungTTSVoice_pt_BR_f00
system/app/SamsungTTSVoice_ru_RU_f00
system/app/SamsungTTSVoice_ru_RU_f00_ICLM
system/app/SamsungTTSVoice_th_TH_f00
system/app/SamsungTTSVoice_th_TH_f00_ICLM
system/app/SamsungTTSVoice_vi_VN_f00
system/app/SamsungTTSVoice_vi_VN_f00_ICLM
system/app/SamsungTTSVoice_zh_CN_l02
system/etc/init/samsung_pass_authenticator_service.rc
system/etc/permissions/privapp-permissions-com.microsoft.skydrive.xml
system/etc/permissions/privapp-permissions-com.samsung.android.authfw.xml
system/etc/permissions/privapp-permissions-com.samsung.android.dkey.xml
system/etc/permissions/privapp-permissions-com.samsung.android.samsungpass.xml
system/etc/permissions/privapp-permissions-com.samsung.android.spayfw.xml
system/etc/permissions/privapp-permissions-com.sec.android.diagmonagent.xml
system/etc/permissions/privapp-permissions-com.sec.android.soagent.xml
system/etc/permissions/privapp-permissions-com.sec.bcservice.xml
system/etc/permissions/privapp-permissions-com.wssyncmldm.xml
system/etc/permissions/privapp-permissions-meta.xml
system/etc/sysconfig/digitalkey.xml
system/etc/sysconfig/meta-hiddenapi-package-allowlist.xml
system/etc/sysconfig/preinstalled-packages-com.samsung.android.dkey.xml
system/etc/sysconfig/preinstalled-packages-com.samsung.android.spayfw.xml
system/etc/sysconfig/samsungauthframework.xml
system/etc/sysconfig/samsungpassapp.xml
system/hidden/SmartTutor
system/preload/Facebook_stub_preload
system/preload/Instagram_stub_preload
system/priv-app/AppUpdateCenter
system/priv-app/AREmoji
system/priv-app/AREmojiEditor
system/priv-app/AuthFramework
system/priv-app/BCService
system/priv-app/Crane
system/priv-app/CpAgent
system/priv-app/CIDManager
system/priv-app/DiagMonAgent97
system/priv-app/DigitalKey
system/priv-app/DeviceQualityAgent37
system/priv-app/DeviceQualityAgent38
system/priv-app/EsimKeyString
system/priv-app/EsimClient
system/priv-app/EuiccService
system/priv-app/EuiccGoogle
system/priv-app/FBInstaller_NS
system/priv-app/FBServices
system/priv-app/FotaAgent
system/priv-app/OdaAgent
system/priv-app/OMCAgent5
system/priv-app/OneDrive_Samsung_v3
system/priv-app/PaymentFramework
system/priv-app/PayNow
system/priv-app/SamsungBilling
system/priv-app/SamsungCarKeyFw
system/priv-app/SamsungMessages
system/priv-app/SamsungPass
system/priv-app/SmartCallProvider
system/priv-app/SKMSAgent
system/priv-app/SkpmAgent
system/priv-app/SOAgent77
system/priv-app/SamsungPositioning
system/priv-app/SPPPushClient
system/priv-app/StickerFaceARAvatar
"

PRISM_DEBLOAT+="
app
etc
HWRDB
preload
priv-app
sipdb
"

OPTICS_DEBLOAT+="
configs
"

# eSIM
if $SOURCE_IS_ESIM_SUPPORTED; then
    if ! $TARGET_IS_ESIM_SUPPORTED; then
        SYSTEM_DEBLOAT+="
        system/etc/permissions/privapp-permissions-com.samsung.android.app.esimkeystring.xml
        system/etc/permissions/privapp-permissions-com.samsung.euicc.mep.xml
        system/etc/sysconfig/preinstalled-packages-com.samsung.android.app.esimkeystring.xml
        system/etc/sysconfig/preinstalled-packages-com.samsung.euicc.xml
        system/priv-app/EsimClient
        system/priv-app/EsimKeyString
        system/priv-app/EuiccService
        "
    fi
fi
