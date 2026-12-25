# Why Family Frame: features, responsibilities and intended use

This catalog describes Android **0.15.0 / build 47**, manager **0.15.4**, and launcher
**0.5.1 / build 6** as of December 25, 2026. It records implemented behavior and the intended
household workflow. The physical pilot is a rooted Akimart ZN-DP1002 running stock Android
8.1 on Rockchip RK3326; other devices and a larger fleet have not been certified.

The [MIT License](../LICENSE) and [personal-project/no-support disclaimer](../DISCLAIMER.md)
apply. Project-specific software and guides were created entirely with AI at the owner's
direction. Screenshots, historical tests and this feature list are not a functionality guarantee.

Start with [photo sharing](#administrator-choose-who-sees-which-photos),
[on-frame controls](#person-using-the-frame-playback-and-day-to-day-controls),
[remote settings](#which-settings-can-the-administrator-change-remotely),
[updates](#software-releases-and-approval), [household examples](#typical-household-configurations),
or [current limitations](#boundaries-and-current-limitations).

## The reason for the project

The goal is to give family members photo frames that are pleasant to use while one person
looks after sharing and maintenance from home. A recipient should not need to understand
Immich API keys, Docker, Cloudflare or software releases just to enjoy their photographs.

The requirements included independently chosen photos for each recipient, several Immich
accounts on one frame, useful offline playback, local hide/unhide, shared settings, device
status, consent for remote help, and an owner-approved software-update path. The setup also
needed to preserve the original Frameo application while containing its update traffic and
providing the controls missing from a repurposed device without normal Android navigation.

[ImmichFrame](https://immichframe.dev/docs/overview) and
[Immich Kiosk](https://github.com/damongolding/immich-kiosk) are established alternatives
worth evaluating first. They may be a better and more polished choice for another household.
This project reflects the owner's desired combination and workflow; it is not an exhaustive
comparison or a claim that a particular feature is unavailable in those projects today.

## How the pieces fit together

```mermaid
flowchart LR
    I[Existing Immich server] -->|Selected photos through read-only APIs| M[Separate Family Frames controller]
    A[Administrator on trusted LAN] -->|Access key| M
    G[Public GitHub APK releases] -->|Download and verify local copy| M
    M -->|HTTPS through Cloudflare and per-frame authentication| F[Family Frame Android app]
    F -->|Heartbeat, settings and cache inventory| M
    L[Startup chooser] -->|Default after countdown| F
    L -->|Manual fallback| O[Original Frameo app]
```

The manager includes both the admin website and the controller API. In the pilot it runs
on the same Ubuntu VM as Immich in a separate Docker Compose project and data volume.
It uses read-only Immich APIs; it does not change Immich's database, application or Compose
project. Home Assistant is not required. The Rethink VPN is a local traffic-control component,
not a private network tunnel back to the family server.

## Administrator: choose who sees which photos

| Feature | What it allows |
|---|---|
| Named frame records | Create a record for each physical frame, then use Connect a frame to generate a one-use, 15-minute setup code. |
| Saved device identity | Enrollment saves a credential for that frame. It is independent of the Immich source account and does not require repeated recipient login. |
| Several photo accounts | Add read-only API keys from users on the configured Immich server. Both recipients may use one account, or different accounts. Keys remain on the controller. |
| Several libraries on one frame | Attach multiple sources and choose albums/photos from each. The browser labels albums by library; media, assignments and hidden state are scoped to their source. |
| Whole-album sharing | Select an album to include its current and future eligible images. Included photo choices appear inherited rather than requiring individual selection. |
| Individual sharing | Browse and handpick specific photos without sharing a whole album. Browsing by itself does not share anything. |
| Camera uploads | Explicitly share managed camera uploads as a collection, or browse it and select individual images. The controller uses the installation's Immich path metadata, not direct access to a Windows drive. |
| Independent recipient choices | Mom and Dad can receive different albums from User's Library. Changing one frame's assignments does not change the other's. |
| Source maintenance | Validate and replace a library's existing API key, including the default source. A failed replacement retains the old connection. |
| Frame lifecycle | Rename a frame, reset its saved login and re-enroll, detach a source, or remove a frame record. These actions do not delete Immich originals. |
| Administrator access key | Sign in with the manager access key and explicitly replace it. It stays in browser memory; refresh/sign-out requires re-entry. |

A library is an API identity, not a separate frame login or a folder name. To use another
Immich user's photos, create/configure that user's source key and attach the source. No new
Immich account is required simply because another frame is added. This is one administrator's
household dashboard, not a multi-tenant service with separate recipient administrator roles.

## Person using the frame: playback and day-to-day controls

| Feature | Behavior |
|---|---|
| Photo-only slideshow | Plays downloaded photos from the assigned collection. Videos are excluded. |
| Touch controls | Tap the photo for readable album/date captions on the left and Previous, Pause/Resume, Next and Settings on the right. Buttons visibly respond to presses. Controls hide again. |
| Swipe navigation | The image follows a horizontal finger drag. A committed swipe changes photo; a short drag springs back. Previous uses viewing history. |
| Pinch zoom and pan | Inspect the current cached image, zoom back toward the whole-photo view and pan while zoomed. Changing photo resets zoom. |
| Photo duration | Choose how long a photo stays visible, from 5 seconds to 1 hour. |
| Fit or Fill | Fit shows the whole photo; default Fill scales without stretching and normally aligns to the bottom. |
| Face-aware framing | Optional Immich face geometry helps protect people when cropping. When a safe Fill crop cannot retain the group, whole-photo Fit may leave borders. Person names/identities are not sent to the frame. |
| Fades | Optional crossfades for automatic photo changes; swipe motion remains directly interactive. |
| Countdown line | Optional thin reverse progress bar along the bottom. Pause stops the countdown. |
| Photo order | Shuffle, Chronological, Photos On This Day (Mixed), Today, or Latest Only (Static). Online Shuffle uses a persistent full-library no-repeat cycle; offline shuffle avoids immediate repeats. |
| Local library switches | Turn an attached source off/on in Slideshow configuration without removing its saved album choices. |
| Hide a photo | Tap the red X, confirm Do Not Show Again, and hide it for this frame/source. Offline choices queue for reconnect. |
| Hidden Images | On-device gallery with previews and Unhide. This gallery is on the app, not the management website. |
| Cached Library | Paged small previews with Previous/Next/Refresh and an X to request another cached selection. Previews do not expand. |

**Hide**, **replace a cached photo** and **delete an Immich original** are different actions.
This software provides the first two and does not delete your Immich photographs. A cache
replacement can allow that photo to return after later assignment changes; hiding is the
persistent per-frame preference. Unhiding makes a photo eligible again, not necessarily next.

## Every on-device settings area

| Settings section | Available controls and information |
|---|---|
| Display & sound | Brightness and media volume, subject to the hardware's actual limits. |
| Slideshow configuration | Duration, Fit/Fill, order, nested On This Day settings, fades, countdown line and attached-library switches. |
| Geographic | Search a city/town/postal code and select a match, or enter coordinates and an optional name manually. Choose weather visibility, Fahrenheit/Celsius, detail level, size and side; Check weather now and see errors. The world-map picker has been removed. |
| Sleep schedule | Daily sleep/wake times in the selected timezone. Equal times disable the schedule. Supported hardware backlight switches fully off while Android stays awake and playback pauses. Tap wakes for 1 minute by default; choose 1, 2, 5, 10, 15 or 30 minutes. |
| Date & time | Startup time sync, Sync time now, manual date/time and timezone; optional on-screen clock, seven date/time formats, text size and side. |
| Wi-Fi | Scan networks, connect/reconnect saved networks, inspect network details and disconnect, with a way back to photos. Android may require scan/location permission. |
| Storage | Charts for photo/staging/other/free storage, adjustable photo byte allowance and confirmed Clear saved photo cache. Clearing keeps enrollment and sharing choices. |
| Cached Library | Review locally cached previews and request a per-photo replacement. |
| Hidden Images | Preview hidden photos and unhide them locally. |
| Sync & activity | Current phase, progress counts, bytes, current-pass transfer speed, last success, failures/retries and a temporary rolling log. |
| Connection | Controller address, saved connection setup, configurable proxy headers, explicit insecure-HTTP opt-in, Check server certificate and manual photo sync. |
| App updates | Installed/offered version, startup checks, manual Check for updates now, download/install, and Android app-update permission controls. |
| Remote support | Approve/stop support and the physical-only Allow Unattended Remote Session option. |
| About & controls | App, manufacturer/model, chipset/board, Android/firmware, display, memory and network-protection status; guarded maintenance, USB debugging, chooser and confirmed Restart/Power off. |

Clock and weather are optional persistent widgets. Clock defaults to the left, weather to
the right. Each can use either side; when sharing a side the narrower box goes above the
wider one. Faint backplates and text shadows aid readability. They move above captions and
controls when those appear. Weather includes temperature, condition/icon and available daily
high/low; feels-like, humidity and wind are optional. Failed/offline weather is hidden and
an error is shown in settings rather than displaying a stale substitute.

Location search and forecasts go through the authenticated controller to fixed Open-Meteo
services, with GeoNames/Open-Meteo attribution and bounded requests/cache. No GPS location
or photo EXIF location is automatically selected. The location name can appear on the widget.

## Which settings can the administrator change remotely?

| Setting or action | Physical frame | Management website |
|---|---|---|
| Duration, Fit/Fill, brightness/volume, sleep hours and timezone | Yes | Yes |
| Photo order and On This Day mix/prefetch | Yes | Yes |
| Clock/weather visibility, formats, location, size, side and weather details | Yes | Yes |
| Photo-cache byte allowance | Yes | Yes |
| Maximum main cached-photo count | Reported on the frame | Configurable |
| Album/date caption visibility | Follows managed preference | Configurable |
| Fades and countdown line | Local preference | No |
| Album/photo assignments and attached source accounts | Local source on/off only | Managed here |
| Replace one cached selection | Yes | Queued for next successful sync |
| Hide/unhide gallery | Yes | No |
| Wi-Fi, server/header setup, USB, time-sync startup preference and install permission | Local controls | No direct setting |
| Startup update checking and unattended-support consent | Local controls | Cannot be enabled remotely |

Supported local shared edits apply immediately and queue durably where supported. Connected
settings polling continues while Settings pauses automatic photo work. A newer manager edit
to the same field wins an offline conflict; unrelated edits can both apply. Browser forms
refresh untouched values while preserving unsaved edits. Some server-backed operations still
need a connection; not every settings action is available offline.

## Management: see status and help from home

- Dashboard with independent frame records, recent online/offline status and last seen.
- Connection/status view with uptime, installed software, sleep state, last sync and errors.
- Storage charts and reported photo-cache allowance, counts and free space.
- Hardware including Rockchip RK3326 / RK30 / rk3326 S101 LCD101 on the pilot, plus Android/API,
  firmware, architecture, display/density and RAM.
- Reported cached-photo inventory with paged previews and replacement requests. Previews are
  retrieved from Immich; the inventory is the frame's last report, not a live disk view.
- Screenshot-and-tap remote support. The owner approves by default, sees an indicator and Stop
  control, and the session expires. Only the frame user can enable unattended approval locally.
- Replace administrator/source keys and reset an individual frame credential independently.

Heartbeats are roughly every 30 seconds; a frame is considered offline after 90 seconds
without contact. Online means recently checked in, not proof that the panel is displaying
correctly. Remote support controls the Family Frame app window, not Android's entire desktop:
system/permission windows and protected connection/support screens are excluded. It is not
a video stream or remote shell; sessions expire after three minutes.

## Software releases and approval

The server can check a public GitHub APK repository manually or periodically, download a
verified local copy, and add it to its offline catalog. Automatic checking is optional;
Check GitHub now works independently. The interval is disabled when scheduled checking is off.

1. Publish a stable APK release with its required version/size/hash manifest.
2. The controller imports it **awaiting approval**. Existing cached releases survive a GitHub outage.
3. To try it on one frame, an administrator can use **Releases** then **Send to a frame**. Select the frame and pending version and choose **Send test build**. This leaves global approval unchanged. Use **Follow latest approved release** to end the test pin. When ready, the owner can approve the build for all following frames.
4. The app verifies the download, package, version and original signer. The recipient still
   confirms Android installation. No unattended install or silent firmware update is provided.

With startup checking enabled, an available update shows a persistent top notice offering
Update or **Do Not Update**. It has no timeout and never installs itself. A higher offered
version prompts again; a cold app start/reboot checks and offers the latest eligible version
again. A specific version pin takes precedence, including an explicit test pin. An older pin cannot bypass Android's
downgrade/signature rules. Automatic notices can be disabled locally; manual checks remain.

The administrator can download catalog APKs, upload a signed APK manually, and configure
retention (latest five by default). Assigned copies and the latest approved release are
protected, so the catalog can exceed the nominal retention count. This is the Family Frame
app update path; launcher, manager, firewall and firmware upgrades are separate operator tasks.
See [release operations](github-releases.md).

## Latest Only (Static)

Use this mode for a family event or a single changing portrait. The frame holds one photo until a new eligible selection is ready. Timed rotation, manual slide changes and alternating libraries pause in this mode.

In **Frame settings**, set **Photo order** to **Latest Only (Static)**. The frame user can also choose this order. Only the administrator can select a collection. The picker lists every album and Camera Uploads from each attached library.

| Album choice | Eligible photos |
| --- | --- |
| All enabled libraries | Only the frame's usual assignments across enabled libraries |
| A fully shared album or Camera Uploads | All eligible photos in that collection |
| A collection with individual picks and no whole share | Only those picks, including new ones as you select them |
| An unassigned collection with no picks | The whole collection, including future additions, for Latest Only playback |

For a vacation, choose **Camera Uploads** from the correct library. Check the access note below the picker, then choose **Save settings**. You can follow new uploads without sharing them in Shuffle or creating an Immich album. Only the latest eligible photo is shown. Hidden photos and disabled libraries stay excluded.

A direct pick counts in every collection containing that photo within the same library. Sharing an overlapping whole album does not count as a direct pick. A saved partial selection waits if its last pick disappears. Existing restricted filters keep their access on upgrade. To expand one, choose **Allow album in Latest Only** when offered and save.

To end the exception, choose **All enabled libraries** and save. Switching modes alone remembers the album for next time. Allow the frame to sync, since a disconnected frame can still show its last saved photo.

The manager checks for new members between polls. A newly added old scan can replace a recent capture. On first use or when several photos appear together, it compares Immich upload times, then capture times. Exact ties use the lowest original Immich photo ID, which matched the tested phone album. Other clients can sort ties differently. A grid position alone cannot establish when a photo joined an album.

When disconnected, the frame holds its cached selection, including after a restart. If a replacement is still downloading, the previous eligible photo can remain visible if saved. With neither photo available the frame waits for sync. It never shuffles unrelated saved photos in this mode. A successful sync picks up changes automatically.

## Today: a chronological daily stream

Today shows only captures from the current full calendar date in the frame's time zone, in capture-time order. It loops through the day, discovers newly uploaded captures, and resets at local midnight. Camera uploads participates only when shared to that frame. Empty days wait for photos; old photographs uploaded today remain old captures. The main offline sample stays intact. See [Today setup, caching and validation](today-playback.md).

## Cache, reconnect and On This Day

For rotating modes, online-first selection covers every eligible assigned photo,
independently of the offline cache target. A matching cached file is reused without another
image download. Otherwise the next photo downloads ahead of display. Request failures fall
back to valid saved photos and the app retries online automatically. Ordinary online Shuffle
visits each asset once per cycle using a persisted cursor; manual history navigation and
weighted On This Day choices can intentionally repeat. Separate duplicate-looking Immich
asset records remain separate choices; no perceptual duplicate detection is provided.

The main cache is a stable random sample of up to **500 photos by default** from the union
of assigned eligible photos. Direct selections have equal sampling weight. Normal polling,
date changes and presentation edits do not deliberately reshuffle the whole cache. Changing
assignments resamples it; overlapping unchanged files are reused. Added/removed eligible
photos can change which files belong in that bounded sample.

The default byte allowance is **512 MiB**, configurable from 64 MiB to 16 GiB, with a
**1 GiB free-space safeguard**. The main photo count is configurable from 1 to 1,000.
Byte limits include staging and supporting photo files, so fewer photos may fit. The
allowance never promises more usable storage than the physical data partition can provide.

On This Day matches the current month/day across years within assigned photos. It mixes
matches with other online photos when connected, or cached photos when offline, reducing emphasis when only a few matches exist. The
default target is 50%, capped at about 10% per ready matching photo. A supplemental online
working set defaults to 24, configurable from 0 to 100; it shares the byte/free-space budget
and cannot evict the main cache. No matches means ordinary shuffle. This avoids a one-photo
birthday taking over the entire day. See [the detailed cache/mix guide](multiple-libraries-and-management.md).
Supplemental files are additional to the main photo count, so inventory can exceed 500 even
when the main target is 500; everything still shares the same byte allowance.

The bounded online working window keeps at most the current and next files in addition to
the offline sample, within the same byte/free-space budget. It does not resample that cache
on every advance. Under space pressure it can replace lower-priority offline files. See
[online playback and validation limits](online-playback.md).

After connectivity returns the frame retries synchronization. Successful reconciliation
removes photos/albums no longer assigned or available; an offline device cannot learn a
deletion immediately. Metadata caching, polling and downloads make new-photo delivery
eventual rather than instant. Cached photos remain useful during an upstream outage.
Settings pauses automatic photo sync/decode work; heartbeats, shared settings, clock/VPN
recovery and approved support continue. Explicit sync/cache actions remain possible.
The activity log is bounded to 100 entries and 32 KiB and resets with the process.

**Assignment limits are not the slideshow pool size.** Defaults are 200 whole albums and
1,000 individually selected photos per frame across its sources; photos included by a whole
album do not consume direct-photo slots. These budgets are configurable up to 5,000 albums
and 20,000 direct choices. For example, 20 albums containing 10,000 photos plus 50 direct
selections use 50 direct slots; the frame samples up to its separate 500-photo cache target.
Enumeration still has bounds (25,000 photos per album, 100,000 managed uploads); the records
have pilot caps of 100 sources/100 frames, not a demonstrated fleet-capacity promise.

## Appliance, connection and update containment

- A dark Home chooser defaults to Family Frame after ten visible seconds, can pause its
  countdown and retains manual Frameo fallback. Returning to it restores its launch behavior.
- Frameo remains installed/enabled. Its network policy is independent of launching it; the
  launcher shows the blocking status and keeps Frameo available as an offline fallback.
- Both standalone stock updater packages are disabled on the recognized firmware. Frameo's
  integrated updater is contained separately through Rethink's per-app firewall, always-on
  VPN and lockdown. Keep Frameo blocked to contain its integrated updater.
- The app checks/retries recovery of the pinned VPN. New/unknown app blocking is configured;
  a complete device-wide Family Frame-only allowlist has **not** been established.
- Controller URL and custom edge headers are configurable and retained privately. Changing
  between addresses for the same controller can retain enrollment; a different controller
  requires a new setup code. Insecure HTTP requires explicit opt-in; HTTPS validation remains on.
- The pilot uses a Cloudflare tunnel and whole-host custom-header gate for public access,
  plus separate admin/frame authentication. Trusted-LAN admin access avoids that public edge
  route. The edge header is not itself an Immich login or a frame identity.
- Startup clock recovery uses a saved lower bound and public time sources; manual sync/timezone
  and certificate checks remain available. It does not promise battery-backed clock retention.
- Authorized USB debugging, guarded maintenance and graceful Android Restart/Power off are
  exposed on the tested hardware. No network ADB is enabled.

The public hostname, API keys, edge secret, admin access key and individual device credentials
serve different purposes. No credentials belong in a public repository or screenshot.
See [Cloudflare setup](cloudflare.md), [update protection](update-protection.md), and
[the measured network review](network-review.md).

## Typical household configurations

| Situation | How to configure it |
|---|---|
| Mom and Dad both use your photos | Add User's Library once; enroll separate frames and select different albums/photos for each. |
| Mom later gets her own scanned archive | Add her restricted Immich source key, attach it to her frame, choose its scanned-photo albums and optionally retain User's Library too. |
| One frame combines several accounts | Attach the desired sources and select albums from each. The recipient can turn an attached library off locally. |
| Only selected phone uploads should be shown | Browse Camera uploads and handpick photos without selecting the entire collection. |
| Every eligible new upload should follow | Explicitly share the whole Camera uploads collection, accepting that it is broader than a curated album. |
| A recipient has unreliable internet | Build a useful cache before handoff; keep count/bytes within device capacity. New sharing and remote help wait for reconnection. |
| A recipient dislikes a particular picture | Hide it on that frame, or replace only its cached selection; neither action deletes the source original or changes another frame. |
| You want to test updates gradually | Import an APK, review/approve it, and pin frames as needed. Unpinned followers receive the latest approved offer; recipients confirm installation. |

A normal handoff is: prepare and protect the matching device; deploy the separate controller;
add read-only sources; name/enroll the frame; choose photos and preferences; let the cache
fill; test external/reconnect behavior and an update; then give the recipient simple Wi-Fi,
tap/swipe, hide/unhide, support-consent and graceful-power instructions. They can then enjoy
the slideshow while the administrator changes sharing and checks status from home.

## Boundaries and current limitations

- One physical pilot has been exercised. Multi-source/multi-record code and tests do not
  establish long-term fleet reliability or broad Android/device compatibility.
- Photo-only playback; no video player, Immich uploads/editor or deletion of source originals.
- No built-in recipient account portal, multi-administrator roles, arbitrary shell, full
  Android remote desktop, remote Wi-Fi-password distribution or remote power-on.
- Backlight sleep checks the supported PWM driver/control on API27 or later, without a firmware-build allowlist. Host schedule tests and hardware helper/touch tests passed; complete Activity acceptance and overnight endurance follow owner installation. A powered-off frame still needs physical power-on.
- Android 8.1/factory root remains. VPN containment does not make the device fully hardened;
  most preinstalled app traffic has not been converted to a default-deny allowlist.
- Stock firmware boot artwork is unchanged. Recovery entry was observed, but full menu
  navigation, RESET behavior and complete firmware restoration are not proven fallback paths.
- Atomic settings/manifest writes and staged downloads reduce partial-write damage; they
  do not guarantee survival of abrupt power loss or clock retention after shutdown.
- New albums, removals, remote commands and updates need connectivity and successful polling.
  Offline removal is not remote erasure, and the cache represents a sample of eligible photos.
- Final APK installation is user-approved. Public time, weather, geocoding and GitHub remain
  external dependencies with their own availability, limits and terms.
- This remains an unsupported personal AI-created project. There is no obligation to answer
  questions, fix issues, maintain compatibility or provide assistance; Issues and PRs are disabled.

For exact rebuilding and operational checks, follow [the main guide](../README.md),
[operations](operations.md), and [validation and unverified behavior](validation.md).

## Alternate Libraries

Choose Daily, Weekly or Monthly in Slideshow configuration to give one enabled shared library the full slideshow for a calendar period in the frame time zone. Off preserves mixed playback. All existing photo orders work within the selected account; the offline cache remains intact. See [calendar behavior and rollout](alternate-libraries.md).

## Backlight sleep and touch wake

App0.10.0 replaces dimmed sleep with supported backlight power-off, pauses playback and restores the display on touch or schedule. The Display & sound wake-duration dropdown defaults to one minute and is also managed remotely. See [hardware guards, recovery and validation](backlight-sleep.md).

App0.10.1 corrects the saved-login startup placeholder and first-photo wake behavior. Backlight capability checks replace firmware-build allowlists. Manager0.10.0 remains compatible.

## Simulated evening light and photo controls

Optional pre-sleep dimming (Off by default) fades over 1–6 hours and catches up on late enable/startup. Manual edits temporarily hold or cancel the cycle; pre-simulation brightness returns for wake. Status is available locally/remotely. Top/Bottom image alignment and vertical dragging retain face-aware Fill, Fit, pinch and horizontal navigation. A Libraries submenu preserves a compact main page and requires at least one enabled source. See [complete behavior and validation](display-controls.md).

App0.11.1 treats temporary touch wake as an idle timeout: touches and swipes restart the configured interval. See [sleep behavior](backlight-sleep.md). Manager0.11.1 code remains unchanged.




## Both caches offline and compact library settings0.14.0

Primary photos download up front; secondary previews accumulate during online playback. Both tiers can play offline using saved/local order, dates, library rotation, enabled sources and presentation. Primary sample/gallery stay separate from secondary/temporary files. Management saves attachments and overrides together with one Save libraries action, and both interfaces use compact library rows. See [behavior and safeguards](secondary-cache-and-libraries.md).


Wi-Fi **Known Networks** includes out-of-range saved entries and individually confirmed Forget actions. See [network removal behavior](known-wifi-networks.md).
