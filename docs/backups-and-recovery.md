# Backups, rollback and recovery evidence

## Before customization

Choose a private destination outside every Git repository; the pilot used `C:\Frame-Backups`.
Ensure sufficient free space. Firmware/configuration captures can contain personal data,
network credentials, authorization keys and tokens. Never upload them to GitHub Releases.

```powershell
pwsh -File .\scripts\Backup-Configuration.ps1 -Serial '<FRAME_SERIAL>' -BackupRoot 'C:\Frame-Backups'
pwsh -File .\scripts\Backup-LogicalFirmware.ps1 -Serial '<FRAME_SERIAL>' -BackupRoot 'C:\Frame-Backups' -ProbeOnly
pwsh -File .\scripts\Backup-LogicalFirmware.ps1 -Serial '<FRAME_SERIAL>' -BackupRoot 'C:\Frame-Backups'
```

Read the scripts before running. They require the recognized firmware/layout and reject
repository-contained backup locations. Logical reads are read-only; do not turn their device
paths into write commands. Keep manifests and checksums with the private images, with another
copy on separate storage. A live configuration capture is best-effort, not an atomic user-data snapshot.

The pilot verified **16 logical regions** (the first 8 MiB plus rknand0p1–p15), totaling
**3,414,687,744 bytes**, with exact transferred hashes. This is not a full NAND/OOB dump,
does not include all user data, and has **not been used for a proven firmware restore**.

## What recovery actually proved

`adb -s <FRAME_SERIAL> reboot recovery` entered stock Android Recovery twice. The menu had
Reboot system now, Reboot to bootloader, Apply update from ADB/SD/USB card, Wipe data/factory
reset, Wipe cache, Mount /system, logs/tests, Power off and Recovery System.

With Reboot system now already highlighted, a brief physical power press selected it and
returned to normal Frameo. Touch taps and a straight swipe did not move the selection.
Recovery ADB was unauthorized; there are no apparent volume keys. Complete menu navigation,
recovery update installation, bootloader restore and factory reset were **not tested**.
The RESET pinhole's duration/behavior is unknown. A video of a different model is not evidence
that this device's pinhole restores firmware or avoids data loss.

A USB keyboard through OTG with simultaneous power is unverified. An Anker A7518 hub and
CB-C71 PD dock did not provide a working power-plus-keyboard setup in the pilot. Do not
assume a generic USB-C splitter solves the frame's power/data-role negotiation.

## Practical rollback hierarchy

1. If Family Frame works, open Settings → About & controls → startup chooser and select Frameo.
2. If Android and USB ADB work, use the launcher's guarded `Set-Launcher.ps1 -Launcher Frameo -OpenHome`.
   This changes Home, not firmware. Frameo APK and data remain installed throughout.
3. Restore the two stock updater package states only from the policy script's saved state file,
   if intentionally returning to stock operation. Decide separately whether Frameo network may be allowed.
4. If the UI is stuck, use the physical power menu's Restart while keeping power connected.
5. If Android cannot boot, stop and obtain an exact board/firmware restoration method before
   making partition changes. Recovery access plus backup files is not yet a demonstrated unbrick path.

Do not wipe, flash, factory-reset, uninstall the fallback or experiment with pinhole timings
as a routine fix. The current project deliberately stays at reversible application-level changes.
