# Preventing stock updates before internet access

Use [the standard firewall profile](firewall-standard.md) on every frame; APK installation alone does not apply it. That guide includes the tested system-DNS exception and verification gates.

There are **two independent update paths**. Both were addressed, while keeping Frameo installed
and enabled as a selectable fallback.

## 1. Disable the separate stock updater packages

On the exact recognized firmware, run the guarded host script over authorized USB:

```powershell
pwsh -File .\scripts\Set-StockUpdaterPolicy.ps1 -Serial '<FRAME_SERIAL>' -Mode Disable
```

It records original per-user enabled states in a private diagnostics state file, then disables
`com.adups.fota` and `android.rockchip.update.service` for Android user 0. Keep that state file
with your private backups. This changes package state, not firmware or package data.
To restore the recorded original states:

```powershell
pwsh -File .\scripts\Set-StockUpdaterPolicy.ps1 -Serial '<FRAME_SERIAL>' -Mode Restore -StateFile '<saved-state-file>'
```

Inspect and retain the readback. Do not substitute an unconditional enable of both packages:
one may originally have been disabled. The Rockchip service shares Android's system UID 1000;
do not block shared system UID1000 merely as an updater-package fix. The [strict profile](firewall-standard.md) separately tests system traffic containment and Wi-Fi/DHCP reconnection on the supported pilot hardware.

## 2. Block Frameo's integrated network/self-updater

Frameo can update itself independently. Package disabling above does not stop that route.
The pilot uses [Rethink](https://github.com/celzero/rethink-app), package
`com.celzero.bravedns`, pinned **0.5.8 / code 20000070**, ARMv7. Obtain the corresponding APK
from [the pinned official release](https://github.com/celzero/rethink-app/releases/tag/v0.5.8) assets; verify package, version, ABI and signature before
installation. Do not assume the latest Rethink release still supports Android 8.1.

Pilot signer certificate SHA-256:
`1f32d432e81a1dc5c00aafeb0c6636cd7819965d174420e59db9675dff7a88e9`.

1. Stay offline. Install the pinned APK through ADB; open Rethink and complete its VPN consent.
2. Select **DNS and Firewall** mode and enable **Block all except bypassed apps and IPs**. DNS-only and legacy firewall-only profiles do not match the current deployment baseline.
3. In the app's per-application rules, block `net.frameo.frame`. Allow Family Frame and the
   Rethink service to perform their intended traffic, keeping Family Frame inside the VPN with **Bypass Universal**. Apply the exact controller-host exception for the observed system resolver UID as described in the standard profile. Resolve package UIDs on this device;
   do not reuse numeric UIDs copied from a different installation.
4. In Android VPN settings select Rethink as **Always-on VPN**, and enable **Block connections
   without VPN** (lockdown). With working root, read back the equivalent user-0 settings:

   ```powershell
   & $adb -s '<FRAME_SERIAL>' shell settings --user 0 get secure always_on_vpn_app
   & $adb -s '<FRAME_SERIAL>' shell settings --user 0 get secure always_on_vpn_lockdown
   ```

   Expected: `com.celzero.bravedns` and `1`. Saved settings alone are not a live packet test.
5. Install our launcher and Family Frame. Their root policy checks verify the pinned integration,
   Frameo's uniquely owned UID, active VPN and lockdown before allowing network changes.
   Family Frame's foreground guardian also checks the active tunnel and OS IPv4/IPv6 prohibition
   guard. Keep this hardware-specific integration pinned unless explicitly revalidated.
6. On an isolated hotspot with **no internet**, exercise protection and a graceful reboot.
   Verify the VPN returns, the two updater packages remain disabled, Frameo stays blocked and
   Family Frame can use its permitted path. Test fail-closed behavior when Rethink restarts.
7. Only then enable the hotspot's cellular data and test the frame controller. Never connect
   an uncontained Frameo installation merely to find out whether it self-updates.

On the pinned Rethink build the blocked Frameo policy is firewallStatus 5 / connectionStatus 0;
the deliberate allowed state uses connectionStatus 3, with tempAllowEnabled 0. Our integration
uses Rethink's own root broadcast actions after guarded identification; it does not edit the
Room database directly. These are private version-coupled details, not a stable Rethink API.

## Deliberately allowing Frameo internet access

The chooser provides an explicit Frameo network option. Launching Frameo is separate from
allowing it network access. Normally launch it with **network blocked**. An intentional Allow
persists across app exits and reboots and can permit Frameo's self-update/download services.
There is no automatic temporary allow. When finished, choose Block again and confirm the
policy readback before leaving the frame unattended.

The firewall does not stop a user-approved Family Frame update; those are authenticated,
same-signer APK updates managed by our controller. It also cannot stop an offline firmware
flash or physical factory reset. See the recovery guide for the limits of the fallback.

## Broader network restrictions

The pilot also blocks new/unknown app connections, but most preinstalled packages remain allowed.
A full Family Frame-only network allowlist has not been applied. Preserve DHCP/system UID1000,
DNS and time recovery when designing one. See [the measured review](network-review.md).


Launcher0.5.1 removes the Frameo Allow/Block network button and all rule-changing commands. Keep Frameo blocked as an offline fallback. Older launchers retain the incompatible control; leave it unused until updated. See [the current behavior](launcher-offline.md).
