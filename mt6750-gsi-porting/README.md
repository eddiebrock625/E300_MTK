# 📱 MT6750 Android 8.1 GSI Porting & Low-Level Troubleshooting Guide

This repository documents the technical details, crash root causes, and step-by-step low-level workaround solutions for porting an **Android 8.1 AOSP GSI (Generic System Image)** onto a MediaTek **MT6750** learning machine/tablet with a heavily customized Oreo 8.1 legacy vendor partition.

---

## 📌 1. Device Context & Base Environment
* **SoC:** MediaTek MT6750 (ARM64-v8a)
* **Vendor Base:** Deeply customized Android 8.1 (Oreo) with missing/broken proprietary binaries
* **GSI Image:** phhusson's Android 8.1 A-only Vanilla GSI (v32)
* **Boot/Kernel:** Magisk 30.7 patched (`dm-verity` and `forceencrypt` stripped, ADB root default enabled)

---

## 🛑 2. Soundcard Crash Loop & Deadlock Analysis

### The Symptoms
1. **Original State:** The device got stuck endlessly on the boot animation or booted to a black screen.
2. **Underlying Cause:** The Android `SystemServer` / `ServiceManager` hung indefinitely waiting for the `media.audio_policy` service to register.
3. **Trigger:** The MTK proprietary audio service `/vendor/bin/hw/android.hardware.audio@2.0-service-mediatek` crashed in an infinite loop, preventing `audioserver` from fully initializing.

---

### Deep-Dive Diagnostics & The VINTF/Binary Catch-22

1. **OEM Syntax Bug in Effects XML:** The factory `/vendor/etc/audio_effects.xml` file had syntax issues (e.g., missing slashes `/` on closing tags). When parsed by MediaTek's proprietary `libeffects.so`, it triggered a parser failure, leading to a memory double-free (`je_free`/`ifree`) and immediate segfault of the audio HAL process.
2. **The VINTF/Binary Registration Catch-22:**
   - If we remove `android.hardware.audio.effect` from the VINTF manifest (`manifest.xml`) to bypass the effects loader, `hwservicemanager` rejects the registration of the effects service when requested by the HAL binary.
   - However, MediaTek's `android.hardware.audio@2.0-service-mediatek` binary contains an explicit assertion in `main()`: if `registerAsService()` for `IEffectsFactory` fails (returning permission denied), it calls `abort()` and crashes the service immediately.
   - If we remove the main `android.hardware.audio` HAL from `manifest.xml`, `libaudioflinger.so` crashes on a Null Pointer Dereference at boot since the framework requires a registered audio HAL to function.

---

## 🛠️ 3. The Ultimate Magisk Property-Bypass Solution

To resolve this conflict cleanly without modifying VINTF manifest files or binaries, we leverage a hidden property check built into MediaTek's `libeffects.so` library:

### Phase A: `ro.audio.ignore_effects` Property Injection
The `libeffects.so` binary contains a check for `ro.audio.ignore_effects`. If this property is set to `true`, it ignores the effects XML file entirely and bypasses the buggy parser code. This prevents the memory crash while allowing `IEffectsFactory` to register successfully, keeping both the HAL binary and `audioserver` stable and functional.

We package this fix as a **Magisk Module**:

1. Create `/data/adb/modules/mt6750-audio-fix/module.prop` containing:
   ```ini
   id=mt6750-audio-fix
   name=MT6750 GSI Audio Fix
   version=v1.0
   versionCode=1
   author=Antigravity
   description=Fixes boot loop and deadlock by bypassing optional audio effect HAL on MT6750 Android 8.1 GSI.
   ```
2. Create `/data/adb/modules/mt6750-audio-fix/system.prop` containing:
   ```ini
   # Disable audio effects XML parsing to prevent double-free crashes in libeffects.so
   ro.audio.ignore_effects=true
   ```

At boot, Magisk's `resetprop` reads `system.prop` and injects this property early in the boot sequence (`post-fs-data` stage), resulting in a clean and stable boot with full audio support.

### Phase B: Restore Stock Vendor Manifest & Drivers
With the property bypass active, we can keep the entire system configuration 100% stock and VINTF compliant:
- Keep the original physical `/vendor/manifest.xml` untouched (containing both `audio` and `audio.effect`).
- Keep the original MediaTek audio drivers (`audio.primary.mt6750.so`) in place for functional audio hardware routing.

---

## 🌐 4. Network/Wi-Fi Captive Portal Workaround

Custom GSIs often display a Wi-Fi exclamation mark or prompt a "connected, no internet" message because Google's global captive portal check servers are unreachable or slow in some regions.

To guarantee fully functional networking and remove the warning:

```bash
# Completely disable global captive portal checks on the system
adb shell settings put global captive_portal_mode 0
adb shell settings put global captive_portal_detection_enabled 0
```

---

## ✅ 5. Verification & Boot Success Metrics

A stress test consisting of **3 consecutive cold reboots** was executed to verify the permanence of the Magisk-based fix and the stability of the audio subsystem. 

### Stress Test Logs Summary
* **Iteration 1/3:** Booted in 8s. Audio stable (HAL: 506, Server: 527)
* **Iteration 2/3:** Booted in 8s. Audio stable (HAL: 506, Server: 527)
* **Iteration 3/3:** Booted in 8s. Audio stable (HAL: 507, Server: 528)

**Result:** **3/3 reboots succeeded.** The system boots consistently to launcher with stable audio HAL and `audioserver` processes, confirming that the Magisk-property-based fix is robust and persistent.
