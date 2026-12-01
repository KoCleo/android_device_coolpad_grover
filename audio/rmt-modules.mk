# Boot-time audio support is scoped to Grover. The stock daemon is unmodified.
GROVER_RMT_PATH := $(call my-dir)/rmt
LOCAL_PATH := $(GROVER_RMT_PATH)
include $(CLEAR_VARS)
LOCAL_MODULE := grover_audio_init
LOCAL_VENDOR_MODULE := true
LOCAL_SRC_FILES := audio_start.c
LOCAL_SHARED_LIBRARIES := libcutils liblog
LOCAL_CFLAGS := -Wall -Wextra -Werror -idirafter kernel/kido/msm8909/include/uapi/linux
include $(BUILD_EXECUTABLE)

include $(CLEAR_VARS)
LOCAL_MODULE := libgrover_rmt_path
LOCAL_VENDOR_MODULE := true
LOCAL_SRC_FILES := rmt_path.c
LOCAL_CFLAGS := -U_FORTIFY_SOURCE -Wall -Wextra -Werror
LOCAL_SHARED_LIBRARIES := libdl
include $(BUILD_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := grover_rmt_exec
LOCAL_VENDOR_MODULE := true
LOCAL_SRC_FILES := rmt_exec.c
LOCAL_CFLAGS := -Wall -Wextra -Werror
LOCAL_SHARED_LIBRARIES := liblog
include $(BUILD_EXECUTABLE)

include $(CLEAR_VARS)
LOCAL_MODULE := grover_rmt_storage
LOCAL_MODULE_CLASS := EXECUTABLES
LOCAL_VENDOR_MODULE := true
LOCAL_SRC_FILES := blobs/rmt_storage
LOCAL_STRIP_MODULE := false
include $(BUILD_PREBUILT)
