GROVER_PATH := device/coolpad/grover

PRODUCT_PACKAGE_OVERLAYS += $(GROVER_PATH)/overlay

# Opt-in until Adreno's Android UI path has passed a temporary device boot.
ifeq ($(GROVER_ADRENO_UI),true)
$(call inherit-product, $(GROVER_PATH)/grover-adreno.mk)
else
$(call inherit-product, $(GROVER_PATH)/grover-display.mk)
endif

# Both renderers need Oreo's gralloc2 shims over the selected gralloc0 HAL.
PRODUCT_PACKAGES += \
    android.hardware.graphics.allocator@2.0-impl \
    android.hardware.graphics.allocator@2.0-service \
    android.hardware.graphics.mapper@2.0-impl

PRODUCT_COPY_FILES += \
    $(GROVER_PATH)/rootdir/init.qcom.rc:root/init.qcom.rc \
    $(GROVER_PATH)/rootdir/init.grover.audio.rc:root/init.grover.audio.rc \
    $(GROVER_PATH)/rootdir/init.grover.usb.rc:system/etc/init/init.grover.usb.rc \
    $(GROVER_PATH)/rootdir/ueventd.qcom.rc:root/ueventd.qcom.rc \
    $(GROVER_PATH)/rootdir/fstab.grover.cache:root/fstab.grover.cache \
    $(GROVER_PATH)/rootdir/fstab.grover.data:root/fstab.grover.data \
    $(GROVER_PATH)/rootdir/fstab.qcom:root/fstab.qcom \
    $(GROVER_PATH)/permissions/grover_disable_trust.xml:system/etc/permissions/grover_disable_trust.xml

$(call inherit-product, $(GROVER_PATH)/grover-peripherals.mk)

# Binderized services required by the Android framework.
PRODUCT_PACKAGES += \
    android.hardware.audio@2.0-impl \
    android.hardware.audio.effect@2.0-impl \
    android.hardware.audio@2.0-service \
    android.hardware.light@2.0-impl \
    android.hardware.light@2.0-service \
    lights.msm8909 \
    GroverDisplayEffects \
    FlyIMEWatch \
    android.hardware.keymaster@3.0-impl \
    android.hardware.keymaster@3.0-service

PRODUCT_PROPERTY_OVERRIDES += \
    ro.frp.pst=/dev/block/by-name/config \
    ro.sf.lcd_density=160 \
    ro.config.low_ram=true \
    ro.config.light_idle_delay_ms=120000 \
    ro.config.report_charger_without_battery=true \
    ro.config.disable_ui_animations=true \
    ro.config.animator_duration_scale=0.5

# A long press in off-mode charging continues this boot via Android init.
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += ro.enable_boot_charger_mode=true

# Grover's 3.10 Android USB gadget uses the legacy android_usb sysfs path.
ifneq ($(filter userdebug eng,$(TARGET_BUILD_VARIANT)),)
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += persist.sys.usb.config=adb
endif
