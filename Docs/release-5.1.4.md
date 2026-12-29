## Smoother live wallpapers when minimized

**Fixed a stutter that appeared when you minimized the Duinlicht gallery.** The preview now pauses in the Dock while the desktop keeps animating on its own timer. Restore the gallery and playback switches back to display timing without restarting the scene.

The fix applies to all ten built-in scenes, including Day Cycle. Imported MP4 and MOV wallpapers still use AVFoundation.

### Other changes since 5.0.1

- Choose **Eco (10 fps)**, **Balanced (20 fps)** or **Smooth (30 fps)** in Settings → Live Studio. Balanced is the default.
- Neon Quay reuses skyline geometry and draws lights and rain in groups.
- Enable **Pause when all desktops are covered** to save energy when no wallpaper is visible.
- Battery and full-screen checks run in the background. Unchanged screen layouts no longer trigger unnecessary wallpaper restarts.
- Use **Copy Playback Stats** from the menu bar to share timing details. Copy while minimized to capture that mode.

### Tested

The minimized-window fix was confirmed on a Mac with Neon Quay. Automated tests checked motion in all ten scenes, Day Cycle, pause and resume, and simulated minimize and restore events in all three frame-rate modes.

### Install on Apple Silicon · macOS 14+

Quit Duinlicht from the menu bar. Download **Duinlicht-5.1.4-arm64.zip**, unzip it and replace Duinlicht.app in Applications. Your existing preferences and favorites are preserved.

This build is ad hoc signed and has not been notarized by Apple. macOS may block it on first launch. To verify the download, save SHA256SUMS alongside the ZIP and run `shasum -a 256 -c SHA256SUMS`.
