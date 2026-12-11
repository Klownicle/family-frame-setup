# Standard frame firewall profile

Use this profile for every supported family frame. Existing devices can retain older Rethink settings when the Family Frame APK is updated; an app update alone does not provision or standardize the firewall. Verify the saved policy and real traffic before handing over a frame.

## Baseline

- Pinned Rethink 0.5.8 / code20000070, Android always-on VPN and Block connections without VPN enabled.
- **DNS and Firewall** mode (`brave_mode=2`), **Block all except bypassed apps and IPs** enabled (`universal_lockdown=true`).
- Block unknown-source connections and newly installed apps. No private-IP exclusion or VPN bypass.
- Family Frame: Allow connections and **Bypass Universal** (`firewallStatus=2`, `connectionStatus=3`), inside the VPN. Do not select Exclude or Bypass DNS & Firewall for Family Frame.
- Rethink: preserve its own self-managed rule (`firewallStatus=7`, `connectionStatus=3`).
- Other installed application UIDs: Block (`firewallStatus=5`, `connectionStatus=0`), with no temporary permission. Keep Frameo installed as an offline fallback. Keep the two standalone updater packages disabled.
- On the tested Android8.1 resolver, hostname requests appear as **ANDROID (UID0)**. Keep UID0 subject to universal lockdown, without a general bypass. Trust only the configured controller's exact hostname **For ANDROID**, not For all apps. No wildcard, global domain or custom IP trust is needed.

The current deployment hostname is `frames.example.com`. The UID0 domain exception is a hostname rule, not a DNS-port-only rule: it also applies when that UID connects to that hostname. Unrelated root traffic remains blocked. Do not broadly trust UID0 or other system UIDs to repair DNS. Inspect actual request attribution before applying this workaround on another Android build.

Resolve app UIDs by installed package on each device; they differ between units. Never copy another frame's database, device credentials, UID numbers, API keys or enrollment. Rethink's own resolver configuration must remain usable; controller weather/geocoding requests are made by the manager, not direct frame requests to weather vendors. Family Frame's literal-IP public NTP requests must also pass. A future controller hostname change requires reviewing its scoped DNS exception; this is not an automatic hostname-repair feature in the APK.

## Provisioning and verification

1. Keep USB recovery available. Save a private policy/app-state snapshot outside Git. Confirm the pinned firewall installation, installed package UIDs and saved frame identity.
2. Set the Family Frame exception before enabling universal lockdown. Use Rethink's own controls to save settings; do not edit a running firewall database. For the pinned build only, previously inspected app-owned rule commands can update application rules, but their command result is not proof of success.
3. Enable the combined mode and default-deny rules. Confirm the exact controller-host exception under the actual resolver UID. Verify app rules from a WAL-aware read-only audit and verify the live VPN owner/lockdown, rather than relying solely on the UI.
4. Run normal, certificate-verified authenticated HTTPS under Family Frame's actual UID, with its saved header and login. Verify matching frame identity and a fresh manager heartbeat/successful photo sync.
5. Test the same TLS destination as Frameo and a blocked system UID; those must fail while Family Frame succeeds. Check unrelated root traffic is blocked. Validate time access without changing the clock merely to test it.
6. Reconnect Wi-Fi to exercise association/DHCP, then confirm another successful app connection. Restart Rethink and verify automatic recovery, unchanged policy and saved Android lockdown. These are not power-cut, full-reboot, IPv6-carrier or firmware-recovery tests.

## Pilot alignment, December11,2026

Mom's frame was provisioned with the stricter combined profile; its controller-host exception was added after diagnosing Android resolver attribution. Dad still had the earlier firewall-only configuration. Dad has now been aligned: combined mode, universal lockdown, Family Frame bypass, exact UID0 hostname rule and all75 nonessential package rows blocked. No frame login/header, server, clock, firmware or photo-cache reset was made.

On Dad: actual app-UID authenticated public HTTPS passed with500 selected photos; cached count remained500. Frameo and UID1000 TLS tests failed; an unrelated UID0 TLS test failed. The production time-fetch code obtained a Cloudflare NTP sample without setting the clock. Wi-Fi reacquired an address and subsequent authenticated connection passed. A forced Rethink app stop recovered automatically in about18seconds, with app/domain/IP rules unchanged and Android lockdown enabled. A single post-reconnect manifest-body SSL read failed; the subsequent fresh authenticated request completed. This does not establish uninterrupted connectivity on every carrier.

Mom was not USB-connected for this alignment check; its baseline is the previously recorded policy. On both devices the saved policy is independent of which library or manager enrollment is selected.

## Launcher behavior

Launcher **0.5.1/build6** removes the Frameo Allow/Block network button and all rule-changing commands. It retains read-only blocking status, Check again, Network controls and the offline Frameo fallback. Family Frame remains the automatic default. This is the preferred behavior for the strict profile; no intentional Frameo internet override is supplied.

Older launcher0.5.0 installations still have the legacy Allow control, which does not override universal lockdown or the system resolver restriction. Leave that control unused until the launcher is updated. The manager's Family Frame APK workflow does not deploy the launcher; it uses a separate USB update. See [the launcher change and validation](launcher-offline.md).

Factory root and old Android remain outside the security guarantee of a local VPN firewall. This is a measured containment profile, not proof that a privileged compromise cannot defeat it.
