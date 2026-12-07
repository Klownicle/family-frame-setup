# Rebuild from a stock matching frame

## Preparation and dependencies

Keep a PC with current official Android platform-tools, PowerShell 7, a data-capable USB cable,
private backup storage and a known-good power source. Building our APKs additionally uses JDK 21,
Android SDK platform 33 and build-tools 36.0.0. Release APKs need no build tools to install.
The Ubuntu manager uses Docker Engine with the Compose plugin; reserve disk/RAM independently
of Immich. Keep all new services in a separate project named `family-frames`.

## Safe sequence

1. Complete the hardware/access and backup guides. Leave the frame offline.
2. Disable the two stock updaters. Install and configure pinned Rethink with Frameo blocked,
   always-on VPN and lockdown; verify on an isolated network as described in update-protection.
3. Download the latest launcher and Family Frame APKs from their private GitHub Releases.
   Compare SHA256SUMS and signer information. Keep the private signing materials if you will
   build future updates; release APKs do not contain a reusable private signing key.
4. Install Family Frame **and** the launcher:

   ```powershell
   & $adb -s '<FRAME_SERIAL>' install -r '.\Family-Frame-0.2.3.apk'
   & $adb -s '<FRAME_SERIAL>' install -r '.\Frame-Launcher-0.5.0.apk'
   & $adb -s '<FRAME_SERIAL>' shell am start -n com.klownicle.framechooser/.MainActivity
   ```

5. Preview the dark chooser. Test both apps while Frameo network remains blocked. Make the
   chooser Home only after both destinations are usable:

   ```powershell
   # Run from the launcher repository:
   pwsh -File .\scripts\Set-Launcher.ps1 -Serial '<FRAME_SERIAL>' -Launcher Chooser -OpenHome
   ```

   The guarded script checks the fingerprint, user, packages and resolved Home, with rollback
   on failure. A new unsupported device must be assessed separately. A graceful reboot should
   show the chooser and start Family Frame after ten visible seconds without a tap.
6. Deploy the separate manager using its deployment guide. Create a restricted API key under
   the intended Immich source account: album.read, asset.read, asset.view; add face.read only
   for optional face-aware framing. Save it privately on the controller, never on the frame.
7. In the manager create separate Mom/Dad frame records. Both can initially use one source
   account and independent album/photo assignments. Attach one or more configured source accounts to either frame without changing the other frame’s assignments. A source is an API identity, not a frame login.
8. Generate a one-use setup code for the physical frame. In the app configure controller URL,
   proxy header, and the code. Codes expire after 15 minutes. Enrollment saves the individual
   frame credential locally; routine playback needs no repeated login.
9. Grant requested Wi-Fi scan permissions. Check About & controls → Maintenance controls for
   USB debugging and app-install permission. Consent to install from this source before the first
   remote update. The native settings avoid trapping users in Android's back-buttonless pages.
10. Configure the separate Cloudflare hostname/rule, then allow the isolated hotspot internet.
    Confirm selected photos, heartbeat, reconnect behavior and blocked Frameo updates.
11. Set fit/fill, interval, sleep/timezone, photo order and cache limits. The default cache is a
    random sample of up to 500 unique assigned photos, constrained by bytes/free space.
12. Test user-approved app update, graceful restart, cached playback and USB recovery. Record
    version hashes and your private locations without committing their contents.

## Handoff to a family member

Give them Wi-Fi instructions, tapping for controls, pause/swipe, hide/unhide, sleep/wake and
graceful shutdown instructions. Explain that the app can play offline after caching, a new album
needs connectivity, an update needs their approval and an entirely powered-off frame cannot be
woken remotely. Keep admin access keys, Immich keys and firewall maintenance controls out of
the normal family workflow. Use the app/manager guides for every setting and current limit.
