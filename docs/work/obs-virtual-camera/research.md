# OBS virtual camera missing in browsers — research (2026-12-10)

Why "OBS Cam" doesn't show up in Google Meet on demon, and what others do about it. Data: live checks on demon
with OBS running, plus the sources below.

## What demon has

`programs.obs-studio.enableVirtualCamera` loads v4l2loopback with `exclusive_caps=1`, `video_nr=1`, card "OBS Cam".
With OBS writing to it, `/dev/video1` reports `Video Capture` only (3840×2160 YUYV), which is what V4L2 apps need.

PipeWire has the device (`v4l2_device._sys_devices_virtual_video4linux_video1`) but no `Video/Source` node for it.
The OBSBOT has one.

## Why there is no PipeWire node

With `exclusive_caps=1` the loopback advertises output only until a producer writes, then capture only. WirePlumber
probes the device once, sees output, makes no source node, and never re-probes when the caps flip. Restarting
WirePlumber after starting the virtual camera creates the node, but drops OBS's PipeWire links. Upstream tracks
this as [pipewire#3659](https://gitlab.freedesktop.org/pipewire/pipewire/-/issues/3659), still open; maintainers
treat v4l2loopback as legacy now that apps can publish a native PipeWire source
([scrcpy#4507](https://github.com/Genymobile/scrcpy/issues/4507)). OBS's PipeWire virtual camera,
[obs-studio#5377](https://github.com/obsproject/obs-studio/pull/5377), has been open for about five years.

## Which browsers are affected

- Chromium reads `/dev/video*` directly and lists only devices without output caps, so `exclusive_caps=1` is
  required for it ([OBS forum](https://obsproject.com/forum/threads/virtual-camera-not-recognized-by-chrome-discord.159636/),
  [VDO.Ninja](https://docs.vdo.ninja/common-errors-and-known-issues/obs-virtual-camera-not-working)).
  The PipeWire camera path (`WebRtcPipeWireCamera`) is not enabled in `_chromium.nix` or `chrome://flags`.
- Upstream Firefox ships `media.webrtc.camera.allow-pipewire` off; Fedora turns it on, and its users hit exactly
  this ([RHBZ 2412269](https://bugzilla.redhat.com/show_bug.cgi?id=2412269),
  [RHBZ 2349026](https://bugzilla.redhat.com/show_bug.cgi?id=2349026),
  [Grulich](https://jgrulich.cz/2024/01/30/how-to-use-pipewire-camera-in-firefox/)). Zen inherits upstream's
  `false` ([StaticPrefList.yaml](https://github.com/mozilla-firefox/firefox/blob/main/modules/libpref/init/StaticPrefList.yaml));
  neither Zen's `prefs/` tree nor the profile's `prefs.js`/`user.js` overrides it, so Zen reads V4L2 like Chromium.

## What others do

1. Keep `exclusive_caps=1` for Chromium-based apps ([ArchWiki](https://wiki.archlinux.org/title/V4l2loopback)).
2. Start the virtual camera before opening the browser, or restart the browser after.
3. Keep Firefox on V4L2: `media.webrtc.camera.allow-pipewire = false`.
4. Restart WirePlumber after starting the camera. It works, but it is fragile.

`exclusive_caps=0` makes Firefox and PipeWire see the device but hides it from Chromium. With `exclusive_caps=1`,
only one app can use the camera at a time ([obs-studio#13215](https://github.com/obsproject/obs-studio/issues/13215)).

## Zen needs a device-list refresh, not a restart

Firefox caches the camera list per process (`MediaManager::mPhysicalDevices`) and drops it only on
`DeviceListChanged` ([MediaManager.cpp](https://github.com/mozilla-firefox/firefox/blob/main/dom/media/MediaManager.cpp)).
On Linux that fires from inotify: a file created or deleted in `/dev/v4l/by-path/`
([device_info_v4l2.cc](https://github.com/mozilla-firefox/firefox/blob/main/third_party/libwebrtc/modules/video_capture/linux/device_info_v4l2.cc)).
The loopback flipping to capture creates no file, so a list cached before the virtual camera started stays stale.
Each enumeration itself rescans `/dev/video0..63`, so any invalidation is enough.

Ways to invalidate without a restart, from the source (not yet tried on demon):

- Change any pref MediaManager observes, such as `media.video_loopback_dev` or
  `media.navigator.video.default_fps`; `Observe` calls `DeviceListChanged()` on each change.
- Replug any USB camera, which adds and removes `/dev/v4l/by-path/` links.
- Start the virtual camera before anything in the Zen session asks for cameras; the cache fills on first use.

## Chosen fix: refresh both browsers from the capture-ready uevent

Unreleased v4l2loopback ([442d720](https://github.com/umlaeute/v4l2loopback/commit/442d720), after 0.15.4) emits a
`change` uevent with `ID_V4L2LOOPBACK_CAPABILITIES=:capture:` when a writer starts streaming, and `:video_output:`
when it stops. Chromium's udev watcher treats `change` on `video4linux` as a device change
([udev_watcher.cc](https://chromium.googlesource.com/chromium/src/+/main/device/udev_linux/udev_watcher.cc)).
A udev rule adds `/dev/v4l/by-path/obs-virtual-camera` on `:capture:` and udev drops it on the next event, which is
the inotify signal Firefox waits for. The pin is `overlays/common/media/v4l2loopback-emit-capture-uevent.nix`; the rule is `hosts/common/optional/nixos/obs/virtual-camera.nix`.

PipeWire still gets no node: its v4l2 monitor ignores `change` for a device it already emitted
([v4l2-udev.c](https://gitlab.freedesktop.org/pipewire/pipewire/-/blob/master/spa/plugins/v4l2/v4l2-udev.c)).
Neither browser uses it.

Rejected:

- Always-present device via `keep_format=1`: the loopback then reports capture only, and OBS refuses to open a
  device without `V4L2_CAP_VIDEO_OUTPUT`
  ([v4l2-output.c](https://github.com/obsproject/obs-studio/blob/master/plugins/linux-v4l2/v4l2-output.c)).
- `exclusive_caps=0`: Chromium hides devices that also report output.
- A root helper touching `/dev/v4l/by-path` from an OBS script: the uevent gives the same signal from the kernel.

## Verified in Zen on demon (2026-12-10)

A headless Zen through the `zen-beta` wrapper, throwaway profile, OBS feeding 1920×1080: asking for OBS's camera by
`deviceId` returned track "OBS" with 1920×1080 frames. The OBSBOT failed with `NotReadableError` because OBS holds
it, and plain `getUserMedia({video, audio})` picks the OBSBOT first, so a site that asks for "any camera" plus the
mic reports both as missing. Mics enumerate fine. Pick OBS in the site's camera setting. Running Zen's unwrapped
binary instead finds no mics at all, because the wrapper is what puts libpulse on the path. Don't test with it.

## Gotcha: "Allow" makes Zen open the busy OBSBOT

With a site's camera permission set to Allow, Zen skips its device picker and opens its first camera, the OBSBOT,
which OBS already holds as a source. The request fails, and Meet then reports mic, speaker and camera all as
"not found". Each attempt also leaves an OBSBOT handle open in Zen. Set the site's camera permission to Always Ask,
pick OBS in Zen's prompt, then pick OBS in Meet so it asks for that device by id from then on.
