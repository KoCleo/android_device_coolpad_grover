# Use Grover's own Wi-Fi NV and mixer tables, not Kido's board calibration.
PRODUCT_COPY_FILES += \
    device/coolpad/grover/media/media_codecs.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_audio.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_google_audio.xml \
    frameworks/av/media/libstagefright/data/media_codecs_google_video.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_google_video.xml \
    device/coolpad/grover/wifi/wpa_supplicant_overlay.conf:$(TARGET_COPY_OUT_VENDOR)/etc/wifi/wpa_supplicant_overlay.conf \
    device/coolpad/grover/wifi/WCNSS_qcom_cfg.ini:system/etc/wifi/WCNSS_qcom_cfg.ini \
    device/coolpad/grover/wifi/WCNSS_qcom_cfg.ini:$(TARGET_COPY_OUT_VENDOR)/firmware/wlan/prima/WCNSS_qcom_cfg.ini \
    device/coolpad/grover/wifi/WCNSS_qcom_wlan_nv.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/wlan/prima/WCNSS_qcom_wlan_nv.bin \
    device/coolpad/grover/audio/audio_policy.conf:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy.conf \
    device/coolpad/grover/audio/mixer_paths_msm8909_pm8916.xml:$(TARGET_COPY_OUT_VENDOR)/etc/mixer_paths_msm8909_pm8916.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth_le.xml

PRODUCT_PACKAGES += \
    wcnss_service \
    wpa_supplicant \
    wpa_supplicant.conf \
    android.hardware.wifi@1.0-service \
    android.hardware.bluetooth@1.0-impl \
    android.hardware.bluetooth@1.0-service \
    libbt-vendor \
    libbtnv \
    audio.primary.msm8909 \
    grover_audio_init \
    grover_rmt_exec \
    grover_rmt_storage \
    libgrover_rmt_path \
    vibrator.default \
    android.hardware.vibrator@1.0-impl \
    android.hardware.vibrator@1.0-service \
    tinymix \
    tinyplay \
    tinycap

# KOCO: Restore default audio; keep the MDSP startup guard.
PRODUCT_PROPERTY_OVERRIDES += \
    wifi.interface=wlan0 \
    qcom.bluetooth.soc=smd \
    ro.hardware.audio.primary=msm8909 \
    persist.vendor.grover.audio.off=0

# Private copies of factory QMI libraries; do not replace system components.
PRODUCT_COPY_FILES += device/coolpad/grover/audio/rmt/blobs/libqmi_csi.so:$(TARGET_COPY_OUT_VENDOR)/lib/grover-rmt/libqmi_csi.so
PRODUCT_COPY_FILES += device/coolpad/grover/audio/rmt/blobs/libqmi_common_so.so:$(TARGET_COPY_OUT_VENDOR)/lib/grover-rmt/libqmi_common_so.so
PRODUCT_COPY_FILES += device/coolpad/grover/audio/rmt/blobs/libqmi_encdec.so:$(TARGET_COPY_OUT_VENDOR)/lib/grover-rmt/libqmi_encdec.so
PRODUCT_COPY_FILES += device/coolpad/grover/audio/rmt/blobs/libsmemlog.so:$(TARGET_COPY_OUT_VENDOR)/lib/grover-rmt/libsmemlog.so
