<p align="center">
  <img src="Docs/duinlicht-gallery-en.png" width="100%" alt="Illustration of the Duinlicht gallery on macOS, with Afterglow selected and four dune landscapes below.">
</p>

<h1 align="center">Duinlicht for macOS</h1>

<p align="center">
  Bring your desktop to life with seven original animated landscapes, silent video loops, and 4K wallpapers from Wallhaven.
</p>

<p align="center">
  <a href="https://github.com/QuietPixel404/Duinlicht/archive/refs/heads/main.zip"><img src="Docs/download-en.svg" width="220" height="44" alt="Download source (ZIP)"></a>
</p>

<p align="center">
  <strong>macOS 14+</strong> &nbsp; · &nbsp; SwiftUI &nbsp; · &nbsp; <a href="LICENSE">MIT license</a> &nbsp; · &nbsp; By <a href="https://github.com/QuietPixel404">QuietPixel</a>
</p>

<p align="center">
  <a href="#live-studio">Live Studio</a> &nbsp; · &nbsp; <a href="#installation">Installation</a> &nbsp; · &nbsp;
  <a href="#gallery">5K gallery</a> &nbsp; · &nbsp;
  <a href="#keyboard-shortcuts">Keyboard shortcuts</a> &nbsp; · &nbsp;
  <a href="#faq">FAQ</a> &nbsp; · &nbsp;
  <a href="https://github.com/QuietPixel404/Duinlicht/issues">Report an issue</a>
</p>

## Find your next wallpaper

1. **Explore.** Search for *northern lights* and watch the results appear in the gallery. Scroll down for more, or browse Popular, Latest, and Random.
2. **Preview.** Select a thumbnail and use the arrows to compare wallpapers. Click the heart to save a favorite or choose **Set as Wallpaper**.
3. **Rotate.** Open **Settings** to change your wallpaper hourly, daily, or weekly. Close the window and Duinlicht will keep running in the menu bar.

## Live Studio

Open **Live Studio** in the sidebar. Hover over a scene to see it move, select it for a larger preview, then choose **Set Live Wallpaper**. Adjust **Motion** to slow down or speed up the built-in scenes. They are drawn on your Mac and work offline.

| Scene | Motion |
| --- | --- |
| Afterglow | Warm light and drifting fireflies |
| Sea Breeze | Layers of waves and rippling reflections |
| Moonlight | A moving moon and twinkling stars |
| Amber | Rolling bands of desert gold |
| Petal Pass | Falling petals in front of a mountain |
| Neon Quay | Rain and flickering city lights |
| First Snow | Snowfall over a winter ridge |

**Import Video** adds MP4 and MOV files supported by AVFoundation. Duinlicht loops the video track without audio. Keep the originals in place. Right-click a video to reveal it in Finder or remove it from the library.

Live wallpapers run in a separate layer behind desktop icons while Duinlicht is open. Pause or stop them from the menu bar. Stopping or quitting reveals the regular wallpaper. Photo rotation waits while Live Studio is active.

Desktop playback pauses when the display sleeps or the session locks. In **Settings**, you can also pause on battery or when a foreground app covers an entire screen. Both options are on by default. Full-screen detection uses window bounds and may vary by app. The studio preview has its own pause button.

## Installation

The download contains **source code**. To build Duinlicht, you need macOS 14 or later, Swift 6, and the macOS SDK. The app has been tested on Apple Silicon with Swift 6.4.

1. [Download the ZIP](https://github.com/QuietPixel404/Duinlicht/archive/refs/heads/main.zip) and extract it.
2. In Finder, right-click the extracted folder and choose **Services → New Terminal at Folder**.
3. Run these commands.

```sh
bash build.sh
open Duinlicht.app
```

You can now move **Duinlicht.app** from the project folder to **Applications**. The build script signs the app locally. Apple has not notarized this build.

<details>
<summary><strong>Install with Git</strong></summary>

```sh
git clone https://github.com/QuietPixel404/Duinlicht.git
cd Duinlicht
bash build.sh
open Duinlicht.app
```

</details>

## Gallery

Four original landscapes come with Duinlicht and work offline. Select any image to open its full **5120 × 2880** version.

| [![Afterglow](Docs/dune-0.jpg)](Assets/dune-0.png) | [![Sea Breeze](Docs/dune-1.jpg)](Assets/dune-1.png) | [![Moonlight](Docs/dune-2.jpg)](Assets/dune-2.png) | [![Amber](Docs/dune-3.jpg)](Assets/dune-3.png) |
|:---:|:---:|:---:|:---:|
| Afterglow | Sea Breeze | Moonlight | Amber |

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| <kbd>⌘</kbd> <kbd>F</kbd> | Search Wallhaven |
| <kbd>⌘</kbd> <kbd>O</kbd> | Add photos, or import videos in Live Studio |
| <kbd>⌘</kbd> <kbd>S</kbd> | Save a copy of the selected wallpaper |
| <kbd>⌘</kbd> <kbd>,</kbd> | Open Settings |

## FAQ

<details>
<summary><strong>Do I need an account or API key?</strong></summary>

No. Duinlicht uses the [Wallhaven API](https://www.whvn.cc/help/api) without signing you in. It shows landscape images of at least 3840 × 2160 pixels that Wallhaven labels as safe for work. This label does not guarantee that every image is suitable for every audience.

</details>

<details>
<summary><strong>Can I use multiple displays?</strong></summary>

Yes. Enable **Use all displays** in **Settings** to apply the next wallpaper to every connected display.

</details>

<details>
<summary><strong>Which wallpapers does Duinlicht rotate through?</strong></summary>

Automatic rotation is off by default. Once enabled, it picks from your favorites. If you have no favorites yet, Duinlicht uses the four built-in landscapes.

</details>

<details>
<summary><strong>What stays on my Mac?</strong></summary>

Your settings, favorites, and history of up to 50 wallpapers stay on your Mac. Local photos remain in their original folders. Duinlicht saves downloaded originals in `~/Library/Application Support/Duinlicht`.

Wallhaven receives your search terms and filters. Duinlicht translates a few common Dutch search terms into English and limits searches to 45 requests per minute. Thumbnails and originals load from Wallhaven. Favorites saved in earlier versions may still load from their original providers.

</details>

<details>
<summary><strong>Development and tests</strong></summary>

Run these commands from the project folder to check local previews, saved preferences, filters, sorting, and rate limiting.

```sh
swiftc -swift-version 6 Model.swift Wallhaven.swift Dunes.swift Live.swift LiveGallery.swift Tests/Checks.swift -o /tmp/duinlicht-tests
/tmp/duinlicht-tests
swiftc -swift-version 6 Model.swift Wallhaven.swift Dunes.swift Live.swift LiveGallery.swift Tests/LiveChecks.swift -o /tmp/duinlicht-live-tests
/tmp/duinlicht-live-tests
```

Pass local MP4 or MOV paths as arguments to the live tests to check video import.

Run `bash Tools/art.sh` to regenerate the original app artwork. The project logo is available as [SVG](Docs/logo.svg) and [PNG](Docs/logo.png).

</details>

## License

The source code and original artwork are available under the [MIT license](LICENSE). Wallhaven images belong to their respective creators and are not bundled with Duinlicht. See [Wallhaven’s terms](https://www.whvn.cc/terms) before reusing them.

Duinlicht is an independent project based on [Unsplash Wallpapers](https://github.com/soroushchehresa/unsplash-wallpapers). The original license notice is included.
