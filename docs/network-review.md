# Network containment review â€” December7,2026

**Update, December11:** the legacy findings below are superseded for new deployments by [the standard DNS/firewall default-deny profile](firewall-standard.md). The second pilot frame has been aligned; applying a Family Frame APK alone does not configure Rethink.

This is a measured investigation, not a claim that Android8.1 is secure against privileged
malware. No new broad firewall rules were applied during this review.

Observed on the pilot: Rethink0.5.8 is the always-on VPN, lockdown is enabled, new-app
blocking and unknown-connection blocking are enabled, Frameo's network connection rule
is blocked, and both standalone firmware updater packages remain disabled. USB ADB is
available; no network ADB port was configured. At the sample there were no listening
TCP sockets and the only UDP listener was DHCP port68 owned by Android's UID1000.

The live Rethink database contained78 package rows. Most preinstalled packages had
connection status Allow, rather than a Family Frame-only allowlist. Therefore the
existing protection contains Frameo/update traffic but does not meet a full device-wide
default-deny requirement. Android's OUTPUT policy alone is not an adequate VPN test:
lockdown routing rules must also be checked.

A practical stricter profile would allow Family Frame and Rethink, block unrelated
application UIDs, and test shared system UIDs individually. UID1000 currently owns DHCP
and is shared by Settings, Wi-Fi support and other Android components; blocking it as a
whole can break network setup. Root traffic also needs careful treatment because time,
maintenance and the launcher use fixed root operations. DNS, DHCP, time bootstrap,
the configured controller and transport recovery must survive any profile change.

Apply stricter changes only through a reversible, supported firewall interface, with
USB recovery available, a private export of current policy and isolated-hotspot tests.
Test IPv4/IPv6, reboot, VPN failure, reconnect, DNS/time, manager sync, downloads and
ordinary Settings navigation before using a live remote-family deployment. Do not edit
the running firewall database as a shortcut or block all system/root UIDs blindly.

The frame already has factory root and an old Android kernel. A privileged compromise
could alter local VPN/firewall policy. Separate IoT networking with no access to trusted
LAN hosts adds an independent boundary; allow access only to needed controller/time/DNS
destinations where practical. These protections reduce exposure, not eliminate it.
