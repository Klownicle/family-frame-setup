# Family Frame: hardware and complete rebuild guide

> **Personal AI-created project — no warranty or support.** Project-specific code and
> documentation were created entirely with AI for the owner's personal use. Free to use
> under the [MIT License](LICENSE). Software and instructions are provided **as is**;
> correctness, completeness, functionality, compatibility and security are not guaranteed.
> There is no obligation to provide assistance, maintenance, fixes or updates. Use at your
> own risk; warranty and liability limitations apply to the extent permitted by law.
> Read [the full usage and support disclaimer](DISCLAIMER.md). Third-party rights remain unchanged.

Turn an Akimart ZN-DP1002 Frameo frame into a managed, photo-only Immich family frame.
This guide records the December 2026 pilot and the steps needed to reproduce it later.
The existing Immich server remains a separate, unchanged service.

| Repository | Responsibility | Latest software |
|---|---|---|
| [This guide](https://github.com/klownicle/family-frame-setup) | Hardware, backups, update containment, end-to-end setup | Documentation snapshot |
| [Launcher](https://github.com/klownicle/family-frame-launcher) | Dark Home chooser; Family Frame default; Frameo fallback | 0.5.0, code 5 |
| [Android app](https://github.com/klownicle/family-frame-android) | Slideshow, offline cache, settings and user-approved updates | 0.6.1, code 34 |
| [Manager](https://github.com/klownicle/family-frames-manager) | Admin website, controller API and independent Docker deployment | 0.6.1 |

## Read and execute in this order

1. [Identify the exact hardware and establish USB access](docs/hardware-and-access.md).
2. [Make private backups and understand recovery limits](docs/backups-and-recovery.md).
3. **Before internet access**, [disable stock updater packages and contain Frameo with the VPN firewall](docs/update-protection.md).
4. [Install the apps, select Home, deploy the manager and enroll](docs/rebuild.md).
5. Configure [Cloudflare and local administration](docs/cloudflare.md), then test on a cellular hotspot.
6. Use the [operations and troubleshooting guide](docs/operations.md) and [validation record](docs/validation.md).

The frame remains on its stock Android 8.1 firmware. Root was present in the factory image;
we did not install Magisk, flash a ROM or prove a complete firmware restoration procedure.
Frameo remains installed and enabled. Its network is normally blocked to prevent its
integrated self-updater. Disabling the two separate updater packages alone is insufficient.

Examples use `frames.example.com`, `192.168.1.50` and `<FRAME_SERIAL>`; substitute your values.
The original pilot URL is a non-secret default in the app's connection UI; change it during setup.
No credentials, device images, personal photos or signing keys are distributed here.

* [Multiple libraries, Camera uploads, remote support and current management behavior](docs/multiple-libraries-and-management.md)

* [Network containment findings and remaining work](docs/network-review.md)

* [Weather, location search and clock](docs/weather-and-clock.md)
* [GitHub APK mirroring, approval and persistent notices](docs/github-releases.md)


## Screenshots

See the screenshots in each product repository:

- [Launcher](https://github.com/klownicle/family-frame-launcher#screenshots)
- [Android app settings](https://github.com/klownicle/family-frame-android#screenshots)
- [Manager dashboard and releases](https://github.com/klownicle/family-frames-manager#screenshots)

## Slideshow examples

These actual Android 0.6.1 captures use a public scenic photograph and a generic library
label. The original device configuration and cache were restored after capture.

![Slideshow with controls hidden](https://raw.githubusercontent.com/klownicle/family-frame-android/main/docs/images/app-slideshow.png)

![Slideshow after touching the screen](https://raw.githubusercontent.com/klownicle/family-frame-android/main/docs/images/app-slideshow-controls.png)

Photo: [David McLenachan / Unsplash](https://unsplash.com/photos/K8IlloSJ4fI),
[Unsplash License](https://unsplash.com/license); third-party material, not MIT-licensed.
