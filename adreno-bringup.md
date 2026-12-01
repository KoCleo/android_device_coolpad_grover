# Grover Adreno 304 bring-up

Default builds still use Mesa llvmpipe. Do not mix Mesa and Adreno EGL libraries in `/vendor/lib/egl` when testing on Oreo.

## Device evidence

- `qcom,chipid` is `0x03000400` on the 301A. Normal SPI fbdev is `grover-spi` at 25 MHz.
- In a private mount namespace, Qualcomm EGL 1.4 / OpenGL ES 3.0 reported `Adreno (TM) 304`; a 64x64 pbuffer clear read back `255,0,0,255`.
- With Qualcomm gralloc selected in the private namespace, a 240x204 RGBA8888 ION buffer (stride 288 pixels) imported as `EGL_NATIVE_BUFFER_ANDROID`, was framebuffer-complete (`0x8cd5`), and a GPU clear read back `0,255,0,255` through the CPU gralloc lock. The default gralloc buffer returned `EGL_BAD_PARAMETER` instead.
- Neither test changed the live compositor, SELinux enforcement, SPI settings, or boot/vendor/system partitions.

## Opt-in image build

From the LineageOS SDK in WSL, run:

```bash
python3 device/coolpad/grover/tools/switch-renderer-staging.py adreno
export OUT_DIR=out GROVER_ADRENO_UI=true
source build/envsetup.sh
lunch lineage_grover-userdebug
m -j4 systemimage vendorimage
```

The opt-in build uses the Kido A3xx microcode and EGL binaries, Qualcomm ION allocation, and a separate `framebuffer_grover.cpp` post path. That path locks the rendered ION buffer, copies each visible row using the allocated stride, and pans to a different page of the existing SPI fbdev. It does not depend on the MDSS fb ION-export ioctl or Qualcomm's DSI hardware composer. For a normal Mesa build, `unset GROVER_ADRENO_UI`, run the staging helper with `mesa` instead of `adreno`, then `lunch` in the same `out` directory. The helper only archives named renderer artifacts; do not run it concurrently with a build. Check packaged contents when switching variants; do not flash a mixed system/vendor pair.

Installed on the 301A via TWRP: Android reached boot_completed=1, SELinux remained Enforcing, and SurfaceFlinger reported Qualcomm Adreno (TM) 304. Both GPU microcode files loaded from the packaged vendor image. The on-device OEM prefix hash was unchanged. Two controlled wake trials reached ON; first-draw blocking was 95/77 ms versus 129/109 ms with Mesa at the same 25 MHz. Total framework screen-on timings did not improve in this small sample. Physical swipe feel and visible RGB/color correctness still need user confirmation. The stable build default remains Mesa until the new path is accepted.
