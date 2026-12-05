# Corners

Set the window corner radius for every app on your Mac.

macOS 27 shrank window corners to 16 pt, while the round Liquid Glass toolbar buttons stayed the same size, so the two no longer line up. Corners brings back Tahoe's 26 pt (concentric with those buttons), goes square, or anything in between.

<p align="center"><img src=".github/screenshot.png" width="420" alt="Corners window with the radius dial set to 26 pt"></p>

- A dial to drag, scroll or tap, from 0 to 40 pt, with stops for **Square**, **Sequoia** (10 pt), **Default** and **Tahoe** (26 pt)
- A preview that shows the corner at real size
- After you apply, the running apps that still have the old corners, restarted with one click

## Install

Corners needs macOS 26 or later. Paste this into Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/hinrichb/corners/main/install.sh | sh
```

It downloads the latest release into Applications and opens it. Read [install.sh](install.sh) first if you like, it is a few lines long.

**Or download it yourself.** Get `Corners.zip` from [Releases](https://github.com/hinrichb/corners/releases/latest), unzip it and move Corners to Applications. The app isn't notarized by Apple, so the first time you open it macOS refuses. Go to System Settings > Privacy & Security, scroll down and click **Open Anyway**. You only do this once.

**Or build it.** With Xcode 26 or later:

```sh
git clone https://github.com/hinrichb/corners.git
cd corners
xcodebuild -project Corners.xcodeproj -scheme Corners -configuration Release -derivedDataPath build build
cp -R build/Build/Products/Release/Corners.app /Applications/
```

No Apple developer account is needed for any of these. Releases are built by [GitHub Actions](.github/workflows/release.yml) straight from this source.

## How it works

AppKit reads two private keys from your global preferences each time an app launches:

| Key | Affects |
| --- | --- |
| `NSConvolutionOverride1` | Windows, sheets and alerts |
| `NSConvolutionOverride2` | Panels and utility windows |

Corners writes both keys and does nothing else. It doesn't inject code into other apps, and you don't need to turn off System Integrity Protection. The setting stays when you quit Corners or restart your Mac. Choosing **Default** deletes the keys.

You can also do it without the app:

```sh
defaults write -g NSConvolutionOverride1 -float 26
defaults write -g NSConvolutionOverride2 -float 26
```

Undo:

```sh
defaults delete -g NSConvolutionOverride1
defaults delete -g NSConvolutionOverride2
```

Apps pick up the change the next time they launch. Use 0.01 for square corners, since AppKit ignores 0.

## Good to know

- These keys are undocumented. Apple could stop reading them in any update, and then every app goes back to the default corners.
- An app can open a window without the system frame and draw its own shape; those windows keep their own corners. In testing on macOS 27, Mail, Chrome and Notion (an Electron app) all followed the setting.
- Restarting an app quits it normally, so apps with unsaved work ask first.

## License

[MIT](LICENSE)
