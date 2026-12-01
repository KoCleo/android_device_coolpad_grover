# KOCO: Grover-only Settings subpage, installed on the system side.
LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)
LOCAL_PACKAGE_NAME := GroverDisplayEffects
LOCAL_CERTIFICATE := platform
LOCAL_MODULE_TAGS := optional
# KOCO: No camera or SIM frontend on this watch; keep the underlying radio services.
LOCAL_OVERRIDES_PACKAGES := Camera2 Dialer Stk messaging
LOCAL_SRC_FILES := $(call all-java-files-under, src)
include $(BUILD_PACKAGE)
