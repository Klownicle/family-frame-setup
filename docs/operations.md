# Operation, maintenance and common failures

| Symptom | Check / action |
|---|---|
| ADB says authorizing/unauthorized | Accept the frame's RSA prompt; select its exact serial. |
| ADB offline or absent | Verify frame is responsive; About & controls → Maintenance → USB debugging Off/On. Restart the PC ADB server if needed. If still absent, use the physical power menu Restart. |
| Wi-Fi screen has no Android Back button | Use Family Frame's own Wi-Fi/settings navigation. Physical power-menu Restart returns to Home if stuck in an external Android permission page. |
| Sync/TLS errors after reboot | Check local date/time, timezone and certificate validity in Connection. Use Sync time now or set the clock manually. Never bypass TLS verification. |
| Public admin page is blocked | Expected without the custom header. Use trusted LAN admin URL and access key. |
| Public page loads without header | Check deployed whole-host WAF expression, hostname and skip rules; a controller API header check alone does not block static HTML. |
| Frame online but old photos | Check assignment source, sync progress/errors, hidden/cache-skip choices and byte/free-space limits. Online is a recent heartbeat, not proof all requested files are cached. |
| No update installs automatically | Expected: startup check/offer can be automatic, final APK installation is user-approved. |
| Frameo has no internet | Expected default containment. Deliberate Allow may enable Frameo updates; return it to Block afterward. |
| No slideshow after fully powered off | Turn on physically. There is no verified remote power-on capability. |

The USB cable is also power. Do not unplug it merely to reset ADB. Prefer the app's confirmed
Restart/Power off or the physical long-press power menu; wait for shutdown before removing power.
The stock warning to power off properly still applies. Android restart/shutdown commands use the
normal system path, but unexpected outages can interrupt filesystem writes.

Save private backups of controller state/release files, its environment and each signing key.
Do not regenerate a missing signer and expect Android to accept it as an update. Changing a
source API key or admin key is independent of the frame's device token and edge header.

The red Frameo firmware splash/progress screen still precedes Android Home. Our dark launcher
and app startup artwork are customizable application surfaces; the stock boot artwork has not
been replaced. A `/data/local/bootanimation.zip` override was not established on this firmware.
No partition-write recipe is provided for cosmetic changes.
