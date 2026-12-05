# Corners

Set the window corner radius for every app on your Mac.

macOS 27 shrank window corners to 16 pt, while the round Liquid Glass toolbar buttons stayed the same size, so the two no longer line up. Corners brings back Tahoe's 26 pt (concentric with those buttons), goes square, or anything in between.

<p align="center"><img src=".github/screenshot.png" width="420" alt="Corners window with the Tahoe preset selected"></p>

- Presets: **Square**, **Sequoia** (10 pt), **Default** and **Tahoe** (26 pt), or any value from 0 to 40 pt with the slider
- A preview that shows the corner at real size
- After you apply, a list of running apps that still have the old corners, each one a click away from a restart

## How it works

AppKit reads two private keys from your global preferences each time an app launches:

| Key | Affects |
| --- | --- |
| `NSConvolutionOverride1` | Windows, sheets and alerts |
| `NSConvolutionOverride2` | Panels and utility windows |

Corners writes these keys and does nothing else. It doesn't inject code into other apps, and you don't need to turn off System Integrity Protection. The setting stays when you quit Corners or restart your Mac. Choosing **Default** deletes the keys.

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

## Install

Corners needs macOS 26 or later. Build it from source with Xcode 26 or later:

```sh
git clone https://github.com/hinrichb/corners.git
cd corners
xcodebuild -project Corners.xcodeproj -scheme Corners -configuration Release -derivedDataPath build build
cp -R build/Build/Products/Release/Corners.app /Applications/
```

Or open `Corners.xcodeproj` in Xcode and press Run. No Apple developer account is needed: the app is signed to run locally.

## Good to know

- These keys are undocumented. Apple could stop reading them in any update, and then every app goes back to the default corners.
- An app can open a window without the system frame and draw its own shape; those windows keep their own corners. In testing on macOS 27, Mail, Chrome and Notion (an Electron app) all followed the setting.
- Restarting an app from the list quits it normally, so apps with unsaved work ask first.

## License

[MIT](LICENSE)
