# MT6750 Low-Level Modifications Summary

This document summarizes all low-level system adjustments made to resolve the boot loops, deadlocks, and sound restoration on the MT6750 Android 8.1 GSI.

---

## 📂 1. VINTF Manifest Changes (`manifest_changes.diff`)
To bypass the crash in the audio effects loader, we removed the optional `android.hardware.audio.effect` HAL from the manifest while keeping the mandatory `android.hardware.audio` HAL intact.

A unified diff comparing the stock VINTF manifest (`manifest.xml.bak`) to our modified manifest (`manifest.xml`) is available in the root folder as `manifest_changes.diff`.

### Diff Preview:
```diff
--- /vendor/manifest.xml.bak
+++ /vendor/manifest.xml
@@ -10,10 +10,0 @@
-    <hal format="hidl">
-        <name>android.hardware.audio.effect</name>
-        <transport>hwbinder</transport>
-        <version>2.0</version>
-        <interface>
-            <name>IEffectsFactory</name>
-            <instance>default</instance>
-        </interface>
-    </hal>
```

---

## ⚡ 2. Magisk System Properties (`system.prop`)
We resolved the secondary crash loop (caused by `android.hardware.audio@2.0-service-mediatek` checking for the audio effects HAL registration) by injecting a hidden MediaTek property that tells `libeffects.so` to bypass XML parsing.

**Configuration Added to `/data/adb/modules/mt6750-audio-fix/system.prop`:**
```ini
# Disable audio effects XML parsing to prevent double-free crashes in libeffects.so
ro.audio.ignore_effects=true
```

---

## 🌐 3. Global Settings & Wi-Fi Captive Portal
We resolved the Wi-Fi exclamation mark ("connected, no internet") issue by disabling Google's captive portal check settings.

**Commands Executed:**
```bash
adb shell settings put global captive_portal_mode 0
adb shell settings put global captive_portal_detection_enabled 0
```
This changes the global settings database:
* `captive_portal_mode` -> `0` (Disabled)
* `captive_portal_detection_enabled` -> `0` (Disabled)

---

## 🔊 4. Audio Driver Status
* **Status:** Restored to **Stock**.
* **Path:** `/vendor/lib/hw/audio.primary.mt6750.so` and `/vendor/lib64/hw/audio.primary.mt6750.so`.
* **Note:** The proprietary MediaTek drivers are fully operational and loaded by the HAL service. The sound operates correctly once the XML config parsing crash loop is bypassed by `ro.audio.ignore_effects=true`.
