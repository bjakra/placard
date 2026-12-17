<p align="center">
  <img src="docs/images/app-icon.png" width="128" alt="Placard app icon">
</p>

# Placard

Browse, create, install, and manage PosterBoard wallpapers on iOS.

- Browse community wallpapers and import `.tendies` packages
- Create video wallpapers from clips up to 12 seconds
- View and delete installed wallpapers
- English and Simplified Chinese

<p align="center">
  <img src="docs/images/browse-custom.png" width="360" alt="Wallpaper browser">
</p>

## Build

Requires Xcode 26+ and iOS 26+. Running directly on an iOS 27.3 device from Xcode also needs Xcode 27.3 or later for its device support; an IPA built with an older Xcode still runs there.

Open `placard.xcodeproj` and select your signing team. On the `worse_query` route, also enable the App Group `group.$(PRODUCT_BUNDLE_IDENTIFIER)` in your provisioning profile. The `hotd0g` route needs no App Group. Build and run on your device.

### System versions and signing

Reaching PosterBoard's container uses one of two sandbox escapes, chosen by OS build (see `placard/Exploit/WorseQuery.swift`):

| System | Route | Signing needs |
| --- | --- | --- |
| iOS 26.x, 27.0–27.3 beta 1 | `worse_query` | A usable App Group in the signature and provisioning profile |
| iOS 27.3 beta 2 and later (incl. 27.3 RC) | `hotd0g` | No App Group needed. Sign with an explicit App ID whose `application-identifier` matches the installed bundle ID (no wildcard); a free Apple ID certificate works |

Apple patched `worse_query` in iOS 27.3 beta 2, so it cannot be used there; `hotd0g` was still unpatched in the 27.3 RC at the time of writing, and may stop working in a future update.

On the `hotd0g` route, access additionally needs a FileProvider carrier bookmark. Placard finds one automatically from its shared Documents folder (shared in Files via `UIFileSharingEnabled`) or iCloud Drive; when neither is available it asks once to choose any folder or file under "On My iPhone" / "On My iPad". Only the item's bookmark is saved — the item itself is not read. No Siri entitlement is required for `hotd0g`.

If you build an unsigned IPA with the GitHub Actions workflow (`.github/workflows/release-unsigned.yml`) and your signer cannot change `CFBundleIdentifier` to match your provisioning profile's App ID, pass the optional `bundle_id` workflow input to override `PRODUCT_BUNDLE_IDENTIFIER` at build time without modifying the project file.

## Credits

- [Pocket Poster](https://github.com/leminlimez/Pocket-Poster) — wallpaper workflow
- [GestaltEdit](https://github.com/frs0n/GestaltEdit) / [worse_query](https://github.com/forcequitOS/worse_query) — file access on iOS 26.x and 27.0–27.3 beta 1
- [hotd0g](https://github.com/lostfnm/hotd0g) by Simon Münch (lostfnm) — file access on iOS 27.3 beta 2 and later; carrier handling adapted from [WQ Files](https://github.com/kolbicz/WQFiles)
- [nugget-wallpapers](https://github.com/SerStars/nugget-wallpapers) / [wallpapers](https://github.com/CAPlayground/wallpapers) — community catalog
- [NeoSpring](https://github.com/rooootdev/neospring) — SpringBoard refresh
- [ZIPFoundation](https://github.com/weichsel/ZIPFoundation) — archive handling

Wallpaper artwork belongs to its creators.

## License

[GPL-3.0](LICENSE). Incorporated code retains its upstream license.
