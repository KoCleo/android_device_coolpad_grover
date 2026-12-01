#!/bin/bash
set -eo pipefail
r=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)
cd "$r"
unset OUT_DIR_COMMON_BASE
export OUT_DIR=out
export GROVER_KERNEL_FROM_SOURCE=true
k=$r/kernel/kido/msm8909
o=$r/$OUT_DIR/target/product/grover/obj/KERNEL_OBJ

mode=panel-test
rebuild=false
while (($#)); do
  case $1 in
    --spifb) mode=spifb ;;
    --rebuild-boot) rebuild=true ;;
    *) echo "Usage: $0 [--rebuild-boot] [--spifb]" >&2; exit 2 ;;
  esac
  shift
done

if $rebuild; then
    # Keep the existing build identity when refreshing this local output.
    previous_number=$(cat "$OUT_DIR/build_number.txt" 2>/dev/null || true)
    source build/envsetup.sh
    lunch lineage_grover-userdebug
    if [[ -n "$previous_number" ]]; then
      export BUILD_NUMBER=$previous_number
    fi
    m -j"${JOBS:-4}" bootimage
fi

if ! grep -qx 'CONFIG_FB_MSM_GROVER_PANEL_TEST=y' "$o/.config" ||
   ! grep -q ' grover_test_probe$' "$o/System.map" ||
   [[ ! -s "$o/arch/arm/boot/zImage" ]]; then
  echo 'Shared Grover kernel is missing or not ready. Run with --rebuild-boot once.' >&2
  exit 1
fi

# Compile only the test DTB in the existing Android kernel object directory.
# This make-only override selects a DTB target; it never modifies .config.
cc=$r/prebuilts/gcc/linux-x86/arm/arm-linux-androideabi-4.9/bin/arm-linux-androideabi-
command make -C "$k" O="$o" ARCH=arm CROSS_COMPILE="$cc" \
    "CONFIG_BUILD_ARM_APPENDED_DTB_IMAGE_NAMES=msm8909w-grover-010-$mode" dtbs
python3 "$r/device/coolpad/grover/tools/pack-panel-test.py" "$mode"
