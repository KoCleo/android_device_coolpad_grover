# Grover V2 原厂屏固件勘察

仅静态反汇编和只读 ADB，没有修改固件或设备。

## 首测面板表：BOYI

- V2 `aboot.img`（MD5 `92b1d76c09969ba8f374ab75d7546ac5`，与清单一致）有 `spi:0:qcom,mdss_spi_st7789h_boyi_cmd`。这是镜像中明确指向 BOYI 的名字，但字符串本身不等于实际启动选择。
- V2 `boot.img` 中 `generic_spi_panel_probe`（`0xc030af6c`）用 `devm_kmalloc(dev, 0x4c, 0x80d0)` 分配私有数据。在没有对私有区字段写入的情况下读取 `+0x20`，值为零则选择 `st7789_boyi_on_cmds`，非零则为相邻的 `st7789_boe_on_cmds`；反汇编确认前者传入带 `0x8000` 清零标志的分配路径。故这个固件的 kernel probe 默认走 BOYI。不能从 `zs_boardid=0x10` 单独推导供应商，也不声称已核对实物丝印。
- 当前设备的 `/proc/cmdline` 保留 `mdss_mdp3.panel=0:spi:0:` 和 `zs_boardid=0x10`，`/proc/fb` 为 `mdssfb_d0000`，实际分辨率 240×204，SPI 总线注册 `generic_spi_panel`，背光接口名 `lcd-backlight`。这补强 SPI 证据，但运行时 cmdline 没给出 BOYI 后缀。

## 接线和初始验证

原 DTB：BLSP1 QUP6 `spi@78ba000`，CS0，独立 D/C GPIO31、TE GPIO24、RESET GPIO25；`spi-use-3-wire=0`。面板声明 RGB565、30 fps，面板供电 PM8916 L17 2.85 V、L6 1.8 V；背光走 PM8916 MPP2/PWM。覆用 BOYI 命令表时先按原厂 LP 6 MHz，源驱动处理好 D/C、复位和关屏次序后再测一小块纯色。不要把 DTS 中声明的 HS 100 MHz 当成首测时钟，也不要在未核对 RGB565 顺序前直接接管 Android framebuffer。BOE 表保留作备选。

## 样本校验

`boot.img` 当前 MD5 `8158867c90d220b276436d31adc3a3b7`，不同于历史清单所载 `f9201227b01a8d549f5230c7735dc31b`。不过当前 boot 与同目录 recovery 的完整 kernel payload（包括四份 DTB）逐字节相等，SHA-256 `339970b137fdab801fef84afd9b5701296eed18a7c0a3c1b04709bf0b2d133b4`。据此分析该 payload，不宣称整份 boot 与历史备份相同。

## 3.10 独立纯色诊断

- 只有 Grover defconfig 编入 `FB_MSM_GROVER_PANEL_TEST`；普通 DTB 不匹配驱动的 compatible，不会启用诊断。`msm8909w-grover-010-panel-test.dts` 是独立于正常四份 DTB 的诊断入口，只针对实机确认的板号 `0x10`。DTS 仅驱动 CS0，使用 BOYI 21 条初始化命令、PM8916 L17/L6、复位 GPIO25、D/C GPIO31、MPP2/PWM。此测试不使用 TE，也不注册 framebuffer，不会显示 Android 界面。
- 以 8 bit SPI 发送，线上按 RGB565 高字节在前发送一帧固定绿色；仅在一帧传输成功后开启 20% 背光，约 8 秒后关背光、发送关屏命令并释放供电引用。测试的验证点是屏幕实际显示，日志 `BOYI green test sent` 仅表示传输 API 未报错，不等于屏幕亮了。亮屏期间若有底色或条纹，应记录位置、颜色和持续时间，不要自行改时钟或电压。
- 共用 SDK 原生 `OUT_DIR=out` 和 Android `target/product/grover/obj/KERNEL_OBJ`。先按 README 完整编译 Android；只有 C 驱动变更且不需要重新生成 system 时，才可用 `bash device/coolpad/grover/tools/build-panel-test.sh --rebuild-boot` 增量更新普通 `boot.img`。只改诊断 DTS 时不加参数，只编译诊断 DTB，并复用同一个 zImage 和 ramdisk 打包。两个镜像在同一个 `target/product/grover`，文件名区分，不另开编译目录。试验镜像未签名，未经实机验证，不代表 bootloader 允许临时引导。未确认回退路径前，不写 boot 分区。

历史独立构建（已停止使用）：`out-grover/panel-smoke/boot-grover-010-panel-test.img`，9,510,912 bytes，SHA-256 `f3b3926d5adba2dde61ebe9332da5f6a799f234ee5e96bfc36aef973c3bbe291`。已检查独立 DTB 板号、6 MHz、BOYI 命令表、内核符号、boot 头和 ramdisk 一致性。未启动或刷写。
