# MSM8909 Adreno runtime from the SDK's LineageOS 15.1 Kido vendor tree.
# Import graphics only; do not inherit Kido modem, camera or board HALs.
GROVER_ADRENO_PATH := vendor/kido/k2/proprietary/vendor
GROVER_ADRENO_FILES := \
    lib/egl/eglSubDriverAndroid.so \
    lib/egl/eglsubAndroid.so \
    lib/egl/libEGL_adreno.so \
    lib/egl/libESXEGL_adreno.so \
    lib/egl/libESXGLESv1_CM_adreno.so \
    lib/egl/libESXGLESv2_adreno.so \
    lib/egl/libGLESv1_CM_adreno.so \
    lib/egl/libGLESv2_adreno.so \
    lib/egl/libQTapGLES.so \
    lib/egl/libRBEGL_adreno.so \
    lib/egl/libRBGLESv1_CM_adreno.so \
    lib/egl/libRBGLESv2_adreno.so \
    lib/libadreno_utils.so \
    lib/libgsl.so \
    lib/libllvm-glnext.so \
    lib/libsc-a3xx.so \
    lib/libc2d30-a3xx.so \
    firmware/a300_pfp.fw \
    firmware/a300_pm4.fw

PRODUCT_COPY_FILES += $(foreach f,$(GROVER_ADRENO_FILES), \
    $(GROVER_ADRENO_PATH)/$(f):$(TARGET_COPY_OUT_VENDOR)/$(f))


# Use Qualcomm ION buffers for GPU rendering, without importing the DSI HWC.
PRODUCT_PACKAGES += gralloc.msm8909 libmemalloc libqdMetaData libqdutils libqservice
PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware.egl=adreno \
    ro.hardware.gralloc=msm8909 \
    ro.opengles.version=196608
