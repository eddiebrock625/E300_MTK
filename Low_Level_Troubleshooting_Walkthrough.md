# Walkthrough: MediaTek MT6750 GSI Porting & Low-Level Troubleshooting

We have successfully resolved the system startup deadlock, successfully restored sound output on the tablet using the original MediaTek proprietary audio drivers, and verified stability via reboot stress testing using a clean Magisk module property bypass.

---

## 🔍 Diagnostics & Root Cause Analysis

1. **Why the Previous Reboot Failed:**
   - In our initial test, we deleted the entire `android.hardware.audio` HAL definition from `/vendor/manifest.xml`. 
   - This caused `libaudioflinger.so` to hit a Null Pointer Dereference at boot because the AOSP audio framework requires a registered audio HAL to function. This triggered an infinite crash loop of `audioserver` and locked `SystemServer` into waiting for `media.audio_policy` forever.
2. **The "Bypass Manifest" Catch-22:**
   - Removing the `android.hardware.audio.effect` entry from `/vendor/manifest.xml` blocked `hwservicemanager` from registering the effects factory service.
   - However, MediaTek's `android.hardware.audio@2.0-service-mediatek` binary has a check in `main()`: it insists on registering `IEffectsFactory`. If registration is rejected (returning permission denied), it calls `abort()` and crashes immediately.
3. **The True Solution (Property Bypass):**
   - MediaTek's `libeffects.so` contains a built-in property check `ro.audio.ignore_effects`. If this property is set to `true`, it bypasses parsing `/vendor/etc/audio_effects.xml` entirely. This prevents the memory parser crash loop while letting the effects service register successfully and allowing `audioserver` to load normally.

---

## 🛠️ Implemented Workarounds & Sound Restoration

To restore functional sound output while keeping the system bootable and stable, we implemented a **Magisk module** to inject the required boot property:

1. **Created Magisk Module:**
   - Created `/data/adb/modules/mt6750-audio-fix/module.prop` for module metadata.
   - Created `/data/adb/modules/mt6750-audio-fix/system.prop` containing the property:
     ```ini
     ro.audio.ignore_effects=true
     ```
2. **Kept Stock Manifest & Binary:**
   - Restored `/vendor/manifest.xml` back to its original state (including both `audio` and `audio.effect`).
   - Left `/vendor/bin/hw/android.hardware.audio@2.0-service-mediatek` running normally.
3. **SELinux & Permissions Rectification:**
   - Reset permissions to `644` and restored SELinux context labels (`restorecon`) to ensure all services could launch normally.
4. **Captive Portal Workaround:**
   - Disabled Google Captive Portal detection to clear the WiFi exclamation mark warning.

---

## ✅ Stress Test & Stability Verification

A stress test consisting of **3 consecutive cold reboots** was executed to verify the permanence of the Magisk-based fix and the stability of the audio subsystem. 

### Stress Test Logs Summary
* **Iteration 1/3:** Booted in 8s. Audio stable (HAL: 506, Server: 527)
* **Iteration 2/3:** Booted in 8s. Audio stable (HAL: 506, Server: 527)
* **Iteration 3/3:** Booted in 8s. Audio stable (HAL: 507, Server: 528)

**Result:** **3/3 reboots succeeded.** The system boots consistently to launcher with stable audio HAL and `audioserver` processes, confirming that the Magisk-property-based fix is robust and persistent.
