#!/bin/bash
echo "Starting 3-time reboot stress test..."
SUCCESS_COUNT=0

for i in {1..3}; do
    echo "========================================"
    echo "Reboot iteration $i/3..."
    
    # 1. Reboot
    adb reboot
    sleep 5 # wait a moment for the device to disconnect
    
    # 2. Wait for connection
    echo "Waiting for device to connect via ADB..."
    if ! adb wait-for-device; then
        echo "Error: Device failed to connect via ADB in reboot $i"
        break
    fi
    
    # 3. Request adb root
    echo "Requesting adb root..."
    adb root
    sleep 3
    if ! adb wait-for-device; then
         echo "Error: Device failed to connect after adb root in reboot $i"
         break
    fi
    
    # 4. Wait for boot completion
    echo "Waiting for boot completed property..."
    BOOT_TIMEOUT=120
    BOOT_SUCCESS=0
    for ((t=0; t<BOOT_TIMEOUT; t+=2)); do
        BOOT_COMPLETED=$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r\n')
        BOOT_ANIM=$(adb shell getprop init.svc.bootanim 2>/dev/null | tr -d '\r\n')
        if [ "$BOOT_COMPLETED" = "1" ] && [ "$BOOT_ANIM" = "stopped" ]; then
            echo "Device booted successfully in $t seconds."
            BOOT_SUCCESS=1
            break
        fi
        sleep 2
    done
    
    if [ $BOOT_SUCCESS -eq 0 ]; then
        echo "Error: Device boot timed out on iteration $i!"
        break
    fi
    
    # 5. Check process stability
    echo "Checking audio process stability..."
    # Get initial pids
    PID_HAL_1=$(adb shell ps -A | grep android.hardware.audio@2.0-service-mediatek | awk '{print $2}' | tr -d '\r\n')
    PID_SRV_1=$(adb shell ps -A | grep "S audioserver" | awk '{print $2}' | tr -d '\r\n')
    
    if [ -z "$PID_HAL_1" ] || [ -z "$PID_SRV_1" ]; then
        echo "Error: Audio HAL or audioserver is not running on iteration $i!"
        echo "HAL PID: $PID_HAL_1, Service PID: $PID_SRV_1"
        break
    fi
    
    # Wait 5 seconds
    sleep 5
    
    # Check pids again
    PID_HAL_2=$(adb shell ps -A | grep android.hardware.audio@2.0-service-mediatek | awk '{print $2}' | tr -d '\r\n')
    PID_SRV_2=$(adb shell ps -A | grep "S audioserver" | awk '{print $2}' | tr -d '\r\n')
    
    if [ "$PID_HAL_1" != "$PID_HAL_2" ] || [ "$PID_SRV_1" != "$PID_SRV_2" ]; then
        echo "Error: Audio processes crashed and restarted on iteration $i!"
        echo "HAL PIDs: $PID_HAL_1 -> $PID_HAL_2"
        echo "Server PIDs: $PID_SRV_1 -> $PID_SRV_2"
        break
    fi
    
    echo "Audio processes are stable (HAL PID: $PID_HAL_2, Server PID: $PID_SRV_2)."
    SUCCESS_COUNT=$((SUCCESS_COUNT+1))
done

echo "========================================"
echo "Stress test finished: $SUCCESS_COUNT/3 reboots succeeded."
if [ $SUCCESS_COUNT -eq 3 ]; then
    echo "STRESS_TEST_RESULT: SUCCESS"
else
    echo "STRESS_TEST_RESULT: FAILED"
fi
