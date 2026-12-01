# Grover bring-up builds: USB ADB without an on-screen authorization dialog.
# Keep these before the Lineage common defaults, which enable RSA by default.
ifneq ($(filter userdebug eng,$(TARGET_BUILD_VARIANT)),)
PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    ro.adb.secure=0 \
    ro.adb.usb_only=1 \
    lineage.service.adb.root=1 \
    persist.sys.root_access=2
endif

$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/product_launched_with_n_mr1.mk)
$(call inherit-product, vendor/lineage/config/common_mini_phone.mk)
$(call inherit-product, device/coolpad/grover/device.mk)

PRODUCT_NAME := lineage_grover
PRODUCT_DEVICE := grover
PRODUCT_BRAND := Zeusis
PRODUCT_MODEL := 301A
PRODUCT_MANUFACTURER := Zeusis
