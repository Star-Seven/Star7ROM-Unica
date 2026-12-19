# Opt-in Vulkan renderer switch (persist.sys.unica.vulkan -> skiav), seeded off:
# the Mali driver keeps GL by default on exynos9825. d2xks ships its own vendor
# Vulkan driver, so no upstream libvulkan is imported.
LOG_STEP_IN "- Vulkan renderer property hook"

if ${STAR7_VULKAN:-false}; then
    SET_PROP "system" "persist.sys.unica.vulkan" "true"
    LOG "- Seeded persist.sys.unica.vulkan=true (debug.hwui.renderer=skiavk at boot)"
else
    SET_PROP "system" "persist.sys.unica.vulkan" "false"
    LOG "- Vulkan renderer stays off (STAR7_VULKAN not set)"
fi

LOG_STEP_OUT
