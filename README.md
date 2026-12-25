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

## Why this software exists

The starting point was simple: **give Mom and Dad separate frames, choose what each sees,
and look after those frames remotely without making either person manage a photo server.**
Both frames might initially use **User's Library** with different albums. Later, Mom could
use her own Immich account for scanned memories, or one frame could combine selected albums
from several accounts. The person using the frame should be able to enjoy photos, connect
Wi-Fi, adjust the screen and hide an unwanted picture. The person maintaining it should be
able to manage sharing, see whether it checked in, help with a screenshot-and-tap session,
and approve software updates from one place.

[ImmichFrame](https://immichframe.dev/docs/overview) and
[Immich Kiosk](https://github.com/damongolding/immich-kiosk) are excellent projects to
evaluate first and may be a better, more polished fit for many people. This personal project
grew around the particular combination of household management, offline playback, consent
for remote help, update approval and hardware controls wanted for this rooted Frameo pilot.
That is a statement of personal fit, not a claim that those alternatives cannot manage
multiple displays or offer overlapping features. Check their current documentation when choosing.

## What it can do

| Perspective | Current capabilities |
|---|---|
| Person using the frame | Photo-only playback; tap controls; Previous/Next and Pause; finger-following swipes; pinch zoom/pan; configurable duration, Fit/Fill, fades and countdown line; readable photo captions. |
| Personal preferences | Brightness/volume, daily sleep schedule, time zone, clock formats, optional weather with location search/manual coordinates, text sizes and Left/Right widget positioning. |
| Local library choices | Turn attached libraries off/on locally; hide a photo with confirmation; preview/unhide it in the app; browse cached previews and request a replacement. Immich originals are preserved. |
| Administrator sharing | Name/enroll frames; attach one or several read-only Immich source accounts; select different albums, individual photos or Camera uploads for each frame; replace source API keys. |
| Remote settings and status | Change supported shared settings; see recent online/offline status, uptime, app version, sync/errors, storage charts and hardware including chipset/board; inspect reported cache inventory and queue replacements. |
| Remote assistance | Request a screenshot-and-tap session with on-frame approval and a visible Stop control. Unattended approval can be enabled only on the physical device. |
| Software management | Mirror signed APKs from GitHub. Test a pending release on one frame, approve a release for followers, or pin a version. Each installation requires confirmation on the frame. |
| Offline operation | Bounded persistent photo cache, reconnect/retry, progress and a limited activity log, stale-assignment cleanup after reconnect, configurable space allowance and a 1 GiB free-space safeguard. |
| Appliance setup | Dark startup chooser with Family Frame default and Frameo fallback; separate stock updater disabling; pinned Rethink VPN/firewall containment; guarded USB debugging, maintenance and graceful power controls on the tested hardware. |
| Existing infrastructure | Independent Docker Compose manager alongside Immich, read-only API access, configurable controller URL/custom edge header, individual saved frame credentials, Cloudflare HTTPS route and trusted-LAN administration. No Home Assistant is required. |

**[Read the complete feature catalog, settings ownership, usage examples and limits](docs/features-and-use-cases.md).**
The catalog covers Android **0.15.0** (build 47), manager **0.15.4** and launcher **0.5.1** (build 6).

## Typical intended use

1. **Prepare at home.** Verify matching hardware, preserve private backups, contain stock
   updaters, install the launcher/app, deploy the separate manager and add a restricted Immich
   source key. Create a named frame and enroll it using its one-use setup code.
2. **Choose the recipient's collection.** For Dad, share selected trips and family albums
   from User's Library. For Mom, select a different collection from that same account, her own
   account of scanned photos, or a combination. Sharing Camera uploads is an explicit choice.
3. **Hand over a simple frame.** Connect the recipient's Wi-Fi, confirm a useful cache is
   downloaded, choose display/sleep preferences and explain tap/swipe, hide/unhide and update
   approval. The frame remembers its connection; it needs no routine Immich login.
4. **Maintain it from home.** Add photos to an assigned album or change selections in the
   manager. Connected frames pick changes up through polling and downloads; cached photos keep
   playing through outages. Check status, request remote help when needed, and review/approve
   new APKs before they are offered to following frames.

The hardware evidence concerns the tested rooted Frameo units, not a large fleet or every matching model/firmware. Album changes are eventually synchronized, not instant push delivery. Supported hardware uses guarded backlight-off sleep with temporary touch wake; remote power-on from shutdown is not provided.
In 0.7.0, online playback selects across the full assigned library, reuses matching cached copies, and uses the bounded offline library on request failure. Online Shuffle exhausts its shuffled cycle before repeating. See [online playback](docs/online-playback.md).

| Repository | Responsibility | Latest software |
|---|---|---|
| [This guide](https://github.com/klownicle/family-frame-setup) | Hardware, backups, update containment, end-to-end setup | Documentation snapshot |
| [Launcher](https://github.com/klownicle/family-frame-launcher) | Dark Home chooser; Family Frame default; Frameo fallback | 0.5.1, code 6 |
| [Android app](https://github.com/klownicle/family-frame-android) | Slideshow, offline cache, settings and user-approved updates | 0.15.0, code 47 |
| [Manager](https://github.com/klownicle/family-frames-manager) | Admin website, controller API and independent Docker deployment | 0.15.4 |

## Keep a single photo on screen

For a frame that shows one photo until the family shares another, choose **Latest Only (Static)**. In the manager, choose any album or Camera Uploads from an attached library. A collection with individual picks uses only those picks. Choosing an unassigned collection lets it supply the latest photo for this mode alone. Leave **All enabled libraries** selected to use only existing assignments. The frame keeps the selected photo on screen during outages if a valid copy is saved. See [selection, ties and offline behavior](docs/features-and-use-cases.md#latest-only-static).

Download the [manager 0.15.4 source package](https://github.com/Klownicle/family-frames-manager/releases/tag/v0.15.4), [Android 0.15.0](https://github.com/Klownicle/family-frame-android/releases/tag/v0.15.0) and [launcher 0.5.1](https://github.com/Klownicle/family-frame-launcher/releases/tag/v0.5.1). See [testing a pending APK on one frame](docs/github-releases.md) before approving it for everyone.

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

* [Complete features, intended household use and current limitations](docs/features-and-use-cases.md)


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

* [Online-first playback, cache reuse and offline fallback](docs/online-playback.md)

* [Today: current-day chronological photos and new uploads](docs/today-playback.md)

* [Alternate Libraries: Daily, Weekly and Monthly rotation](docs/alternate-libraries.md)

* [Backlight-off sleep and configurable touch wake](docs/backlight-sleep.md)

* [Scheduled dimming, brightness restoration, photo alignment and library controls](docs/display-controls.md)



## Presentation-only library overrides0.14.0

Android **0.14.0 / build44** and manager **0.14.0** remove per-library Photo Order. Image Alignment and Photo Fit remain in two compact columns with Default inheritance. The main Photo Order controls every eligible library, online and offline. Old order fields are ignored/retired without changing sharing or the primary cache. See [behavior and migration](docs/secondary-cache-and-libraries.md).


## Failed-photo recovery0.14.1

Android **0.14.1/build45** skips an isolated unusable preview and requests a replacement while keeping verified cached files. Online playback advances past bad previews. No manager deployment is needed; manager **0.14.0** is compatible. See [behavior, safeguards and validation](docs/failed-photo-handling.md).


## Known Wi-Fi networks0.14.2

Android **0.14.2 / build46** adds Wi-Fi → Known Networks and confirmed per-network Forget actions, including saved networks outside scan range. Frame enrollment, cached photos and VPN protection are preserved. See [behavior and validation](docs/known-wifi-networks.md).


## Consistent firewall deployment

Use the same [standard DNS/firewall default-deny profile](docs/firewall-standard.md) on every supported frame. It includes the exact controller-host DNS exception, package-based UID resolution and traffic/recovery checks. A Family Frame APK update does not automatically change Rethink configuration.


Launcher **0.5.1 / build6** removes the Frameo network toggle. The offline fallback and read-only blocking status remain. [Behavior and update path](docs/launcher-offline.md).
