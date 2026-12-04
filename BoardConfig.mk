GROVER_PATH := device/coolpad/grover

TARGET_BOARD_PLATFORM := msm8909
TARGET_BOOTLOADER_BOARD_NAME := MSM8909
TARGET_NO_BOOTLOADER := true

TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a7
# The source kernel uses the modern Binder ABI; stock 3.18 uses the 32-bit ABI.
GROVER_KERNEL_FROM_SOURCE ?= true
ifeq ($(GROVER_KERNEL_FROM_SOURCE),true)
TARGET_KERNEL_SOURCE := kernel/kido/msm8909
TARGET_KERNEL_CONFIG := lineageos_grover_defconfig
TARGET_KERNEL_CROSS_COMPILE_PREFIX := $(abspath prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin/arm-linux-androideabi-)
TARGET_USES_64_BIT_BINDER := true
# Qualcomm gralloc needs this kernel's exported ION and MDP ABI.
BOARD_KERNEL_HEADER_DIR = $(TARGET_OUT_INTERMEDIATES)/KERNEL_OBJ/usr/include
BOARD_KERNEL_HEADER_DEPENDENCIES += INSTALLED_KERNEL_HEADERS
else
# Explicit opt-out for stock packaging comparison only.
TARGET_PREBUILT_KERNEL := $(GROVER_PATH)/kernel/zImage-dtb
TARGET_USES_64_BIT_BINDER := false
endif

# Both kernels use a zImage with appended DTBs, not a separate dt.img.
TARGET_KERNEL_ARCH := arm
BOARD_KERNEL_IMAGE_NAME := zImage-dtb
BOARD_KERNEL_BASE := 0x80000000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --second_offset 0x00f00000 --tags_offset 0x00000100
BOARD_KERNEL_CMDLINE := console=ttyHSL0,115200,n8 androidboot.console=ttyHSL0 androidboot.hardware=qcom msm_rtb.filter=0x237 ehci-hcd.park=3 androidboot.bootdevice=7824900.sdhci earlyprintk loglevel=7 printk.time=1
# Keep a boot-time escape hatch while suspend/resume is being verified.
ifeq ($(GROVER_DISABLE_DEEP_IDLE),true)
BOARD_KERNEL_CMDLINE += lpm_levels.sleep_disabled=1
endif
# Bring-up builds only; the kernel verifies Grover DT and the original GPT pad.
ifneq ($(filter userdebug eng,$(TARGET_BUILD_VARIANT)),)
ifeq ($(GROVER_KERNEL_FROM_SOURCE),true)
BOARD_KERNEL_CMDLINE += grover.padlog=1
endif
endif

# Reuse the original 64 MiB OEM GPT entry as LineageOS /vendor (non-A/B).
# Recovery fstab maps /vendor to oem for the standard block OTA generator.
TARGET_COPY_OUT_VENDOR := vendor
TARGET_USE_VENDOR_IMAGE := true
# Physical OEM is 64 MiB; leave the first 64 KiB to stock firmware.
BOARD_VENDORIMAGE_PARTITION_SIZE := 67043328
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := squashfs
BOARD_VENDORIMAGE_SQUASHFS_COMPRESSOR := lz4
TARGET_USERIMAGES_USE_EXT4 := true
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 20971520
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 1288491008
BOARD_CACHEIMAGE_PARTITION_SIZE := 268435456
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_RECOVERY_FSTAB := $(GROVER_PATH)/rootdir/fstab.recovery
TARGET_SCREEN_DENSITY := 120
TARGET_SCREEN_HEIGHT=240
TARGET_SCREEN_WIDTH=240
ANDROID_COMPILE_WITH_JACK:=false

BOARD_SEPOLICY_DIRS += $(GROVER_PATH)/sepolicy

# The ramdisk init has to tell an explicit power-off from a cold charger boot.
TARGET_INIT_GROVER_CHARGER_POLICY := true
DEVICE_MANIFEST_FILE := $(GROVER_PATH)/manifest.xml

# Grover uses the MSM8909 WCNSS and SMD Bluetooth, not a UART controller.
BOARD_ROOT_EXTRA_FOLDERS += firmware persist
BOARD_HAS_QCOM_WLAN := true
BOARD_WLAN_DEVICE := qcwcn
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_qcwcn
WPA_SUPPLICANT_VERSION := VER_0_8_X
WIFI_DRIVER_FW_PATH_STA := "sta"
WIFI_DRIVER_FW_PATH_AP := "ap"
# BT uses the matched Grover stock SMD/NV libraries (see Android.mk).
BOARD_USES_ALSA_AUDIO := true
# Use the vendor-capable CAF audio implementation without changing display/media HALs.
TARGET_QCOM_AUDIO_PATH := hardware/qcom/audio-caf/msm8916
