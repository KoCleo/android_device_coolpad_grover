LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_PRODUCT),lineage_grover)
# KOCO: Keep the watch keyboard's original signature and 32-bit JNI.
include $(CLEAR_VARS)
LOCAL_MODULE := FlyIMEWatch
LOCAL_MODULE_CLASS := APPS
LOCAL_MODULE_SUFFIX := $(COMMON_ANDROID_PACKAGE_SUFFIX)
LOCAL_MODULE_TAGS := optional
LOCAL_SRC_FILES := ime/FlyIMEWatch.apk
LOCAL_CERTIFICATE := PRESIGNED
LOCAL_MULTILIB := 32
LOCAL_DEX_PREOPT := false
include $(BUILD_PREBUILT)

# The original 301A SMD library and its matching NV ABI.
include $(CLEAR_VARS)
LOCAL_MODULE := libbtnv
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_SUFFIX := .so
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := 32
LOCAL_STRIP_MODULE := false
LOCAL_SRC_FILES := bluetooth/libbtnv.so
LOCAL_SHARED_LIBRARIES := libc libm libdl libc++
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libbt-vendor
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_SUFFIX := .so
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := 32
LOCAL_STRIP_MODULE := false
LOCAL_SRC_FILES := bluetooth/libbt-vendor.so
LOCAL_SHARED_LIBRARIES := libc libm libdl libc++ libcutils liblog libbtnv
include $(BUILD_PREBUILT)

include device/coolpad/grover/audio/rmt-modules.mk
include device/coolpad/grover/display-effects/Android.mk
endif
