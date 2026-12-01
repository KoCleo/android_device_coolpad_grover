# Coolpad 301A / Zeusis Grover — LineageOS 15.1 bring-up

这是设备树和设备资料，不是可刷机 ROM。目标 `lineage_grover-userdebug`。

## 设备证据

- `版本2-开机画面dyno/Firmware/system.img` 的 `/build.prop` 标明 `grover`、`301A`、`Zeusis`、Android 7.1.1/API 25、ARMv7、LCD density 240。原系统把 vendor 文件放在 `/system/vendor`，没有独立 `vendor` 分区；`oem.img` 不是 Kido 使用的 squashfs vendor 布局。
- 用户给出的 `boot_Magisk&ADB.img`、V2 `Firmware/boot.img` 和 `Firmware/recovery.img` 内的四份 DTB 逐一 SHA-256 相同。修改版和 V2 boot 的 kernel payload 不完全相同，默认预编译内核取 V2 `Firmware/boot.img`，不借用修改版的 ramdisk。
- `kernel/zImage-dtb`：8,821,072 bytes；SHA-256 `339970b137fdab801fef84afd9b5701296eed18a7c0a3c1b04709bf0b2d133b4`。ARM zImage 结束在 `0x7b6fa8`，后面连续附加四份 DTB；原头 `dt_size=0`。头部页大小 2048，kernel、ramdisk、second、tags 地址分别为 `0x80008000`、`0x81000000`、`0x80f00000`、`0x80000100`。不沿用 Kido 的 ramdisk/tags offset，不把 stock `buildvariant=user` 带入 userdebug。
- boot/recovery/cache 的大小取 V2 固件记录：32/20/256 MiB；system 上限取 V2 ext4 文件系统 `314573 × 4096 = 1288491008` bytes。userdata 大小未从现有证据确认；没有配置 userdata 镜像容量。上机前应以实际 GPT 为准。
- 对照 stock fstab 与本 SDK `system/core/init/devices.cpp`，fstab 使用本 SDK 创建的 `/dev/block/by-name` 链接；不清除 data，保留 FDE footer 配置。原机加密数据跨版本解锁尚未验证。`persist`、modem firmware 的挂载及服务留到相应 HAL 和 sepolicy 接入时处理。

## DTS

`kernel/dts/msm8909w-grover-stock.dtsi` 是从原 DTB 还原的完整树（不是原厂带标签、include 与注释的源文件）。四个 `.dts` 入口仅覆盖 `zeusis,board-id`，顺序与 stock zImage 尾部一致：`010`、`100`、`110`、`000`。实际机器选用哪个入口，需要从运行时设备树读取；不要只按开机画面挑 DTB。

共同的 `qcom,board-id` 为 `<0x8 0x105>`，`qcom,pmic-id` 为 `<0x1000b 0 0 0>`。设备树有 ST7789H SPI 240×204 面板配置及 `focaltech,fts` 触摸配置。Kido K2 可作 MSM8909 平台参考，但不复用它的面板、GPIO、供电表、vendor 镜像或机型 blob。

可用 `dtc -I dts -O dtb` 分别编译四个入口。已用 SDK 中 Kido 内核的 DTC 编译，并以排序反编译结果对比原 DTB；四个结果一致。这里的反编译 DTS 仅作参考，不参与 Android 构建。默认预编译内核仍携带原始四份 DTB；3.10 源码路线使用下方的新 DTS。

## 验证与后续

```sh
cd /mnt/wsl/data/lineage-15.1
unset OUT_DIR_COMMON_BASE GROVER_KERNEL_FROM_SOURCE
export OUT_DIR=out
source build/envsetup.sh
lunch lineage_grover-userdebug
```

已通过 lunch、产品变量、DTS 往返及 `mkbootimg` 头部/内核 payload 检查。未构建完整 boot/recovery/system，未刷机、未验证硬件。

1. 接入与设备匹配的内核源码：stock 是 `3.18.24-g3a749c7`，`kernel/stock-3.18.24.config` 来自原内核 IKCONFIG；SDK 参考树 `kernel/kido/msm8909` 是 `3.10.108`，不是可直接替代的源码。移植前比对 SPI 显示、触摸、PMIC、电源、存储和 USB 驱动，不要把反编译 DTS 直接挂进 Kido 的默认 DTB 构建列表后拿去刷。
2. 预编译内核仅作为打包对照。原内核 `CONFIG_ANDROID_BINDER_IPC_32BIT=y`，所以产品先匹配 32 位 Binder ABI；但解压的内核未找到 `hwbinder` / `vndbinder` 名称，而本 SDK 的 `libhwbinder` 明确打开 `/dev/hwbinder`。应先解决 Oreo Binder/HIDL 内核兼容，再验证启动。另需核对 SELinux/tmpfs、USB gadget 和 FunctionFS，而不是直接套用 Kido 的策略或 USB 配置。
3. 以 Grover 原厂 `/system/vendor` 为基础核对图形、音频、RIL、Wi-Fi、蓝牙、传感器的 HAL/固件和动态依赖，再接入设备专用 init 与 SELinux。确认分区实际容量、bootloader 启动/签名要求和可恢复路径之后，才做实机测试。

## 3.10.108 原厂外设基线（开发中，不刷机）

新 DTS 位于 `/mnt/wsl/data/lineage-15.1/kernel/kido/msm8909/arch/arm/boot/dts/qcom/msm8909w-grover*`，它们不是上面从 3.18 DTB 反编译的文件。公共 DTSI 复用 `msm8909w-wtp.dts` 的五个高通 DTSI，再覆盖 Grover 的板号、保留内存、eMMC/SD、USB、PM8916 PON 按键以及 SPI/FocalTech 连线。四份板号入口按原厂顺序附加。不修改 K2 的 DTS 和 defconfig。

- 已连接的 301A（原厂 Android 7.1.1，内核 `3.18.24-g3a749c7`）只读 ADB 证据：`/proc/cmdline` 有 `zs_boardid=0x10` 和 `mdss_mdp3.panel=0:spi:0:`；`/proc/fb` 为 `0 mdssfb_d0000`；`wm size` 实体尺寸为 240×204；`fts_ts` 在 `78b9000.i2c/i2c-5/5-0038`。没有刷写或重启设备。
- 目前默认使用 3.10 源码与新版 Binder ABI（Android userspace 仍为 ARMv7）；只有显式设置 `GROVER_KERNEL_FROM_SOURCE=false` 才用原厂 3.18 预编译内核作打包对照。Grover defconfig 启用 `binder,hwbinder,vndbinder` 和 `TMPFS_XATTR`。源路线的 Android 选项已检查，`m -j4 bootimage` 已完成打包；没有实机启动验证。
- FocalTech 已在 3.10 DTS/defconfig 启用。`focaltech_core.c` 只为带 `focaltech,enable-dt-supplies` 的板启用 DT 中的 2.8 V / 1.8 V 供电，probe 失败或解绑时撤销 enable；不改变其他机型的供电路径。沿用现有无自动刷固件调用的驱动对象；尚未在 3.10 实机验证触摸。
- 原屏 SPI 节点仍禁用。原 3.18 实际使用 `mdss_spi_panel` 和 MDP3 SPI 路由；3.10 现有 MDP3 不等同于支持该面板。已从原厂内核符号表与命令描述符提取 `kernel/dts/st7789h-stock-commands.dtsi`：BOYI、BOE 各 21 条开屏命令以及共用关屏命令。两个表都有 0x11 后 120 ms、0x29 后 20 ms；原驱动连续开机画面路径可跳过末尾三条。实机选表条件未验证，这份数据未被 3.10 DTS 引用。
- Qualcomm/Linux Foundation 参考：AOSP kernel/msm 提交 `ac5ddcb4a9d24fa2bb3c62f23678d36bef4ac238`（SPI client）与 `45e5c645f2c6830094af82d2cf9d2d2641921156`（MDP3/SPI panel）。后者无法直接应用到本树，且依赖 3.10 没有的 `mdp3_layer.c`，需要手工移植帧缓冲、fence/VSYNC 和 SPI 传帧路径，不能只添加 .c 文件或启用 DTS。上游使用 `qcom,mdss-spi-client`，原厂 SPI client 是 `generic_spi,panel`，需显式处理绑定差异。
- 充电/BMS 的 MTP 示例节点已禁用，不使用参考板电池曲线。后续按原厂 `Zeusis600` 电池数据和本树驱动绑定核对，不用这版验证充电。其余音频、Wi-Fi、蓝牙、传感器、基带和专有 HAL 尚未完成实机适配。


本轮独立内核编译：`out-grover/kernel-3.10/arch/arm/boot/zImage-dtb`，8,867,372 bytes，SHA-256 `fde32dc336ed11189c75d51960bb724784bed88068ed00ff734fbc4ee05483a6`。已验证四份 DTB 按引导顺序附加。

Android `bootimage`（源码路线、`OUT_DIR=out-grover`）：`out-grover/target/product/grover/boot.img`，9,996,288 bytes，SHA-256 `708f07737821d2ec5cde1bb1a7dcd4b2a58108942c2a98c3b1325c151b95c310`。已核对头部装载地址、32 MiB 限额、四份附加 DTB、ramdisk 的 `init`、`init.qcom.rc` 与 `fstab.qcom`。这是未刷写的开发镜像；原屏仍未接入，未构建完整系统镜像，不作为日常或刷机包发布。

## 从 SDK 原生 out 构建完整 Android

```sh
cd /mnt/wsl/data/lineage-15.1
unset OUT_DIR_COMMON_BASE GROVER_KERNEL_FROM_SOURCE
export OUT_DIR=out
source build/envsetup.sh
lunch lineage_grover-userdebug
m -j"$(nproc)"
```

默认输出 `/mnt/wsl/data/lineage-15.1/out/target/product/grover`，共享 Android 的 `obj/KERNEL_OBJ`。上面提到的 `out-grover` 是之前的历史验证产物，不再作为构建目录，也未删除。新增加的 Grover userdebug 的 ADB 默认组合和 legacy FunctionFS 设置未经本轮构建或启动验证；仅在 bootloader 启动到 Android 并运行 adbd 后才有 ADB，不能解决停在 fastboot 的前置问题。单测镜像使用现有完整构建的 ramdisk 和同一 zImage，见 `stock-display-audit.md`。

## 原厂 GPT 布局的完整 OTA（OEM 作 vendor）

- 原厂 GPT 不改：使用标签 `oem`（V2 dump 为 64 MiB），新系统以只读 squashfs/LZ4 挂载在 `/vendor`。之后 stock 的 `oem.img` 内容会被覆盖；刷回原厂时应恢复原厂 `oem.img`，并和对应的 boot/system 配套。不要把 `vendor.img` 对着不存在的 `vendor` GPT 标签刷。
- 系统和 Recovery fstab 都配了 `/dev/block/by-name/oem`。Lineage 的 non-A/B 完整 OTA 原生生成 `vendor.transfer.list` / `vendor.new.dat.br`，并根据 Recovery fstab 将 vendor 块写入 `oem`。不另写 GPT、aboot、modem 或清空 userdata；这不代表 stock 加密数据一定能直接解锁，也不代表 stock Recovery 接受该签名或支持其 updater。首刷须用兼容此包的 Recovery，并保留原厂镜像。
- 已在旧布局的 `out` 编过时，先停止旧构建，然后执行 `bash device/coolpad/grover/tools/migrate-oem-vendor-staging.sh`。只归档旧 `system/vendor` staging，移除 ramdisk 旧 `/vendor` 软链接（非保留的新 `/vendor` 目录），不清理 `out` 或编译对象。再按上面的 `lunch` 执行 `m -j4 bacon`（或 `m -j4 otapackage`）。
- 出包后检查 `unzip -p <完整OTA.zip> META-INF/com/google/android/updater-script | grep -F 'block_image_update("/dev/block/by-name/oem"'`，ZIP 内应有 vendor 块数据。当前只做了本 SDK OTA fstab 解析验证，未生成或刷入完整 OTA。

### 持久启动日志

Grover userdebug 在已挂载的 `/cache` 中写入 `/cache/grover-bootlogs/{early-fs,fs,boot,adbd,zygote,complete}.txt`，每个阶段覆盖自己的上一份快照，最多约 3 MiB；日志头的 boot_id 可区分旧启动留下的阶段。只抓 kernel printk 和写入 kmsg 的 init 日志，不读私有应用日志、不写裸分区。`early-fs` 单独挂载 cache（保留原有 fsck 选项），在主 fstab 挂载之前写入第一份。若在 cache 挂载之前卡住，只能尝试原有的热重启 ramoops 路径。本次变更包含 init 和 SELinux 策略，重新构建一致的 OTA 再验证。

### 内核 pad 分区快照（不依赖 init）

Grover 源码 userdebug/eng 的 boot cmdline 加 `grover.padlog=1`。eMMC 可访问后内核按有限时间表将 printk 尾部写到既有 `pad` 的前 64 KiB。仅接受 `mmcblk0p10` / GPT 标签 `pad` / 1 MiB、整分区全零或此前 Grover 快照且槽外全零。V2 原厂 `pad.img` 是 1 MiB 全零，刷机前请保留备份。无 GPT 布局操作、无擦除、不使用 modem、misc 或 userdata。太早的卡死仍只能尝试 ramoops 或硬件调试。

不必编整包：以既有 Grover 系统和 vendor 为基础增量 `m -j4 bootimage`。卡住后进 TWRP 导出：`adb pull /dev/block/bootdevice/by-name/pad grover-pad.img`。可直接提供原始文件，或用 `python3 device/coolpad/grover/tools/extract-padlog.py grover-pad.img grover-kernel.txt` 校验 CRC 并解出日志。没有签名表示没有可读槽，也可能是没到 eMMC，单凭它不能判断 bootloader 是否交接。有效快照也可能来自更早的一次测试，可结合日志内容判断。

### 3.10 早期启动故障：链接布局

2026-11-30，使用已验证的 lk2nd 和仅驻 RAM 的诊断探针，从 Recovery `console-ramoops` 读到 `GROVER-STAGEU80`。第一次 `printk()` 已完成格式化，但 `log_store()` 复制 33 字节时的实际目标为 `0x00000010`，源为 `0xc1131c8e`。旧 ELF 里的 `log_buf` 初始化值正确（`0xc1132078`），但这个指针位于 `.data.rel.local` 的 `0xc1061dac`，落在 `__mmap_switched` 清零范围 `[0xc105f9a8, 0xc133f748)`。原因是 `.data.rel*` 未在 ARM 链接脚本显式归类，成为位于 BSS 起点之后的孤立段。修复在 `arch/arm/kernel/vmlinux.lds.S` 的 `.data` 内收纳这些输入段以及旧配置下遗留的时钟表尾标记，不删除 `printk`、不更改分区及 boot 打包地址。硬件验证与打包结果分开记录。

### Grover-only watch UI defaults

- The product overlay contributes the watch-shaped native Material buttons,
  larger Settings dashboard rows, a Wi-Fi-only network capability list, and
  the product's existing Settings/SystemUI watch feature opt-ins. Keep the
  normal Android UI type; apps using custom views own their own UI.
- Shared Oreo/Lineage code checks the Grover device name for the default dark
  style, captive portal fallback, lockscreen QS exclusion, carrier label and
  native title chrome. The edge-back code remains restricted to its existing
  system-window allowlist. Other products keep their original defaults.
- `display-effects/Android.mk` suppresses Camera2, Dialer, Stk and messaging on
  this product. It does not uninstall the radio/DSP services needed for PM8916.
