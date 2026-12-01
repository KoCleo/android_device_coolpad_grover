# Render with Mesa on the CPU while the SPI fbdev bridge is being brought up.
# Do not package competing EGL implementations; Oreo can choose by directory order.
GROVER_MESA_PATH := device/rockchip/rk3308/prebuilt/mesa/egl
PRODUCT_COPY_FILES += \
    $(GROVER_MESA_PATH)/libEGL_lp.so:$(TARGET_COPY_OUT_VENDOR)/lib/egl/libEGL_lp.so \
    $(GROVER_MESA_PATH)/libGLESv1_CM_lp.so:$(TARGET_COPY_OUT_VENDOR)/lib/egl/libGLESv1_CM_lp.so \
    $(GROVER_MESA_PATH)/libGLESv2_lp.so:$(TARGET_COPY_OUT_VENDOR)/lib/egl/libGLESv2_lp.so \
    $(GROVER_MESA_PATH)/libgallium_dri.so:$(TARGET_COPY_OUT_VENDOR)/lib/libgallium_dri.so

PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware.egl=lp \
    mesa.libgl.always.software=true \
    mesa.android.no.kms.swrast=true

