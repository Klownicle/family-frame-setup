# Hardware identification and factory access

## Tested unit

| Item | Observed value |
|---|---|
| Product | Akimart ZN-DP1002, advertised 10.1-inch IPS / 32 GB |
| Retail identifiers | ASIN B083SH697H; UPC 639631023517 |
| SoC / board | Rockchip RK3326; RK30 / rk3326 S101 LCD101 |
| RAM | Approximately 954 MiB usable |
| Display | 1280 × 800; mdpi / 160 dpi |
| Android | 8.1.0 / API 27; 32-bit armeabi-v7a and armeabi |
| Firmware | SSA_Frame_20251217 |
| Fingerprint | rockchip/rk3326_go/rk3326_go:8.1.0/OC/025023:user/release-keys |
| Frameo | 1.29.12, version code 60050 |
| Factory root | /system/xbin/su; `su 0 id` returned uid 0 |
| Physical interfaces | One USB-C for power/data, microSD slot, RESET pinhole, power button |

There are no apparent volume buttons or separate micro-USB/DC socket on this unit.
The CPU is adequate for a modest native photo slideshow and background synchronization;
its memory, old OS and 32-bit userspace constrain modern applications. There is no tested
new-Android upgrade path. Boot properties and factory root do not establish ROM compatibility.
SELinux was permissive; an orange boot state / unlocked property was observed, alongside a
verity-enforcing property. Treat it as a trusted family appliance, not a hardened phone.

## Initial access

1. Keep the device off the internet. If setup requires Wi-Fi, use an Android hotspot with
   both mobile data and home Wi-Fi disconnected. Confirm the hotspot stays on without internet.
2. Use a data-capable USB cable from the PC. The same cable powers this frame; leave it connected.
3. Complete the minimum Frameo welcome setup. Open Settings → About → Beta Program → ADB Access
   (wording may differ by Frameo build) and enable it.
4. In PowerShell, run the official Android platform-tools ADB:

   ```powershell
   & 'C:\DevTools\android-sdk\platform-tools\adb.exe' devices -l
   ```

5. Accept the RSA authorization prompt on the touchscreen. `authorizing` or `unauthorized`
   is not ready; require the serial's status to become `device`.
6. Select that exact serial for every command. Inspect without changing partitions:

   ```powershell
   $adb = 'C:\DevTools\android-sdk\platform-tools\adb.exe'
   & $adb -s '<FRAME_SERIAL>' shell getprop ro.build.fingerprint
   & $adb -s '<FRAME_SERIAL>' shell getprop ro.product.cpu.abilist
   & $adb -s '<FRAME_SERIAL>' shell su 0 id
   ```

7. Run `scripts/Collect-Phase1.ps1` and optionally `Collect-UsbPower.ps1` with their documented
   parameters (`Get-Help ... -Full`). Their diagnostics are private and excluded from Git.

Factory `su` supplied access on this exact firmware. There was no rooting exploit, bootloader
flash or Magisk installation. A different retail batch must be re-identified before using
these hardware-specific scripts; do not remove guards just to make a command proceed.

ADB server port 5037 is the PC's local service. We do not enable Android TCP/network ADB.
Use authenticated USB only. See operations for intermittent `offline` and disappearing USB.
