# MarkdownFu

A fast, read-only Markdown viewer for macOS. Open a `.md` file from Finder and read it right away. When you save the file in another editor, the preview updates and keeps your place.

**[Download the latest release](https://github.com/OWNER/markdownfu/releases/latest)**

- macOS 13 Ventura or later, Apple silicon and Intel (one universal app)
- Works offline: no accounts, telemetry, web server or external runtime
- GitHub Flavored Markdown: tables, task lists, strikethrough, fenced code, autolinks
- Live reload, including atomic saves; keeps the nearest heading in view
- Follows light and dark appearance; Find (⌘F, ⌘G, ⇧⌘G) and zoom (⌘+, ⌘−, ⌘0)
- Never writes to your files

## Install

1. Download `MarkdownFu-<version>.dmg` from the [latest release](https://github.com/OWNER/markdownfu/releases/latest).
2. Optional: check it against the `.sha256` file listed next to it:
   ```sh
   shasum -a 256 -c MarkdownFu-<version>.dmg.sha256
   ```
3. Open the DMG and drag **MarkdownFu** onto **Applications**.

### First launch

MarkdownFu isn't signed with an Apple Developer ID, so the first time you open it macOS says it "could not verify" the app. To allow it once:

1. Open MarkdownFu from Applications and click **Done** on the warning.
2. Open **System Settings › Privacy & Security**, scroll down, and click **Open Anyway** next to the MarkdownFu message.
3. Confirm with your password. MarkdownFu opens normally from then on.

Or from Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/MarkdownFu.app
```

To make MarkdownFu the default viewer, choose **MarkdownFu › Make Default for Markdown Files…** and confirm. Or select a `.md` file in Finder, choose **File › Get Info**, pick MarkdownFu under **Open with**, then click **Change All…**.

## Using it

| Action | How |
|---|---|
| Open | Double-click (if default), **Open With › MarkdownFu**, drag onto the Dock icon or a window, ⌘O, **File › Open Recent** |
| Reveal the file | **File › Show in Finder** (⇧⌘R), or the icon in the title bar |
| Reload manually | ⌘R (normally automatic) |
| Find | ⌘F, then ⌘G / ⇧⌘G for next and previous |
| Zoom | ⌘+ / ⌘− / ⌘0 |
| Light / dark | **View › Appearance**: Use System Setting, Light or Dark (remembered) |

Links: `#anchors` scroll within the page. Relative links to `.md` or `.markdown` files open in MarkdownFu. `http` and `https` links open in your default browser. Other links do nothing.

## Security model

MarkdownFu shows untrusted files safely:

- Raw HTML in the Markdown is shown as escaped text, never as markup.
- Page JavaScript is disabled and the page's Content Security Policy allows no scripts. The app's own reader script runs in an isolated WebKit content world.
- All network, `file:` and `data:` loads are blocked by a WebKit content rule list. Remote images show their alt text.
- Images load only when they are inside the document's folder tree after resolving symlinks. They are served through a private URL scheme that checks every request again.
- Files are only ever read. There is no save path in the app.

## Build from source

Requirements: macOS with Xcode 26 or later (swift-markdown 0.9 needs Swift tools 6.2).

```sh
open MarkdownFu.xcodeproj         # then Run (⌘R) in Xcode

# or on the command line:
xcodebuild test -project MarkdownFu.xcodeproj -scheme MarkdownFu -destination 'platform=macOS'
xcodebuild archive -project MarkdownFu.xcodeproj -scheme MarkdownFu -configuration Release \
  -destination 'generic/platform=macOS' -archivePath build/MarkdownFu.xcarchive \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO
scripts/verify-archs.sh build/MarkdownFu.xcarchive/Products/Applications/MarkdownFu.app
scripts/make-dmg.sh build/MarkdownFu.xcarchive/Products/Applications/MarkdownFu.app build/MarkdownFu.dmg
```

Local builds are ad-hoc signed. `Samples/` has documents for manual checks: tables, images, links, live reload and blocked content.

### Project layout

| Path | Contents |
|---|---|
| `MarkdownFu/App` | App entry point and menus |
| `MarkdownFu/Document` | `NSDocument` (read-only), window controller, reader controller |
| `MarkdownFu/Rendering` | swift-markdown → HTML renderer, slugs, image resolution |
| `MarkdownFu/Web` | WKWebView setup, asset scheme, navigation policy, reader JS/CSS |
| `MarkdownFu/Files` | File loading, symlink-safe containment, file watcher |
| `MarkdownFu/UI` | SwiftUI reader, find bar, error view |
| `MarkdownFuTests` | XCTest unit tests |

## Releases

Pull requests and pushes to `main` run the tests (`.github/workflows/ci.yml`).

Pushing a tag such as `v0.1.0` runs `.github/workflows/release.yml`:

1. Run the tests.
2. Archive a universal Release build (ad-hoc signed) and check that it has both the arm64 and x86_64 slices.
3. Package `MarkdownFu.app` with an Applications shortcut in a compressed DMG.
4. Attach `MarkdownFu-<version>.dmg` and its `.sha256` to the GitHub Release for the tag.

No Apple account, certificates or secrets are needed.

```sh
git tag v0.1.0
git push origin v0.1.0
```

## License

[MIT](LICENSE)
