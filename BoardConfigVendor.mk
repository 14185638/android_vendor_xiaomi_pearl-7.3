#
# Automatically generated file. DO NOT MODIFY
#

# Firmware partitions extracted from pearl-ota_full-OS3.0.3.0.VLHCNXM
# (all hashes verified against device/xiaomi/pearl/proprietary-firmware.txt)
AB_OTA_PARTITIONS += \
    apusys \
    audio_dsp \
    ccu \
    dpm \
    dtbo \
    gpueb \
    gz \
    lk \
    logo \
    mcf_ota \
    mcupm \
    md1img \
    mvpu_algo \
    pi_img \
    preloader_raw \
    scp \
    spmfw \
    sspm \
    tee \
    vcp

# Package the dtbo compiled from PEARL kernel DTS instead of the stock radio image.
BOARD_PREBUILT_DTBOIMAGE := $(PRODUCT_OUT)/obj/PACKAGING/pearl_dtbo_intermediates/dtbo.img
