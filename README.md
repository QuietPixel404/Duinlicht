# Duinlicht 5.0 for macOS

Watch the northern lights drift across your desktop, set a different scene for each part of the day, or build a collection from your own photos. Duinlicht lives in the menu bar and includes ten animated wallpapers that work offline.

**[Download for Apple Silicon](https://github.com/QuietPixel404/Duinlicht/releases/download/v5.0/Duinlicht-5.0-arm64.zip)** · [Build from source](#build-from-source) · [Release notes](https://github.com/QuietPixel404/Duinlicht/releases/tag/v5.0)

macOS 14 or later · SwiftUI · [MIT license](LICENSE) · By [QuietPixel](https://github.com/QuietPixel404)

![Home with Polar Lights above previews of Beacon Bay and Saturn Rise and a personal photo library](Docs/home-5.png)

## New in 5.0

- **Home** puts your favorites, history and collections below a live preview. Select a scene and choose **Open in Studio** to adjust it.
- **Three new scenes** bring the collection to ten. Follow the lighthouse beam in Beacon Bay, watch a moon orbit in Saturn Rise, or try Polar Lights.
- **Personal collections** let one photo appear in several groups without duplicating files.
- **Day Cycle** changes the scene four times a day and resumes when you reopen the app.

| [Live Studio](#live-studio) | [Photo collections](#home-and-collections) |
| --- | --- |
| [![Saturn Rise with motion speed, video import and Day Cycle controls](Docs/studio-5.png)](Docs/studio-5.png) | [![Afterglow and Amber in a sample Golden Hour collection](Docs/collection-5.png)](Docs/collection-5.png) |

*These previews show the app’s SwiftUI content panes with a sample library. The sidebar and window controls are omitted.*

[Installation](#installation) · [5K gallery](#gallery) · [Shortcuts](#keyboard-shortcuts) · [FAQ](#faq) · [Report an issue](https://github.com/QuietPixel404/Duinlicht/issues)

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
| Polar Lights | Mint and violet curtains of light |
| Beacon Bay | A lighthouse sweeping across the waves |
| Saturn Rise | A ringed planet and its orbiting moon |

### Day Cycle

Expand **Day Cycle** in Live Studio to choose a built-in scene for each local start time (06:00, 12:00, 18:00 and 22:00). Turn on the switch to start. Playback catches up to the current time after a pause. The cycle resumes when you reopen Duinlicht. Enable **Open at Login** to start it with your Mac.

**Use Only This**, **Stop**, or applying a photo turns off the cycle. Your scene choices and motion speed are saved.

**Import Video** adds MP4 and MOV files supported by AVFoundation. Duinlicht loops the video track without audio. Keep the originals in place. Right-click a video to reveal it in Finder or remove it from the library.

Live wallpapers run in a separate layer behind desktop icons while Duinlicht is open. Pause or stop them from the menu bar. Stopping or quitting reveals the regular wallpaper. Photo rotation waits while Live Studio is active.

Desktop playback pauses when the display sleeps or the session locks. In **Settings**, you can also pause on battery or when a foreground app covers an entire screen. Both options are on by default. Full-screen detection uses window bounds and may vary by app. The studio preview has its own pause button.

## Installation

Download [Duinlicht 5.0 for Apple Silicon](https://github.com/QuietPixel404/Duinlicht/releases/download/v5.0/Duinlicht-5.0-arm64.zip), unzip it, then drag **Duinlicht.app** into **Applications**. Open the app and look for the photo icon in the menu bar. This build is ad hoc signed and has not been notarized by Apple. macOS may block it on first launch.

To verify the archive, download [SHA256SUMS](https://github.com/QuietPixel404/Duinlicht/releases/download/v5.0/SHA256SUMS) into the same folder and run `shasum -a 256 -c SHA256SUMS` there.

### Build from source

The repository ZIP contains **source code**. To build Duinlicht, you need macOS 14 or later, Swift 6, and the macOS SDK. The app has been tested on Apple Silicon with Swift 6.4.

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

## Home and collections

Preview the three newest scenes on Home, then open Live Studio to set one. Use **New Collection** (⌘N) or right-click a photo and choose **Collections**. Checked collections contain that photo. Click again to remove it. Right-click a collection to rename or delete it. Collections store references, so keep local originals in place. Online photos may require a connection.

## Gallery

Four original landscapes come with Duinlicht and work offline. Select any image to open its full **5120 × 2880** version.

| [![Afterglow](Docs/dune-0.jpg)](Assets/dune-0.png) | [![Sea Breeze](Docs/dune-1.jpg)](Assets/dune-1.png) | [![Moonlight](Docs/dune-2.jpg)](Assets/dune-2.png) | [![Amber](Docs/dune-3.jpg)](Assets/dune-3.png) |
|:---:|:---:|:---:|:---:|
| Afterglow | Sea Breeze | Moonlight | Amber |

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| <kbd>⌘</kbd> <kbd>N</kbd> | Create a collection |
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

Your settings, collections, favorites, and history of up to 50 wallpapers stay on your Mac. Local photos remain in their original folders. Duinlicht saves downloaded originals in `~/Library/Application Support/Duinlicht`.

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
