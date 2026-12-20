# Branding: Hubble Settings, About phone, Software information, setup wizard

Module: `overlay/unica/mods/zz_hubble_settings/`. It runs after the base's
`unica/mods/settings`, which adds **UN1CA Settings** (Salvo Giangreco, @salvogiangri) to
SecSettings. HubbleROM keeps all of UN1CA Settings' features and changes only what is listed
here. The small UN1CA mark under the Hubble logo stays as credit.

Status: **untested**. The module was run against a mock decoded SecSettings (strings, colors,
Software information XML, ModelNameGetter); no ROM with it has been built or booted.

## What it changes

| Where | Change |
|---|---|
| Settings home | "UN1CA Settings" entry is named **Hubble Settings**; icon is a ringed planet on `#1d63ed` (the owner's color) |
| Hubble Settings header | owner's banner as background (transparent for now; no wallpaper), Hubble logo in the center (light and dark versions), UN1CA mark below |
| Strings | `unica_settings_title`, `keywords_unica_settings`, `unica_updates_title`: "UN1CA" → "Hubble" in every language. Feature strings stay as they are |
| About phone, model name | `SEC_FLOATING_FEATURE_SETTINGS_CONFIG_BRAND_NAME` = source device (`Galaxy S26 Ultra` for `s26u`, `Galaxy S26+` for `base`). Also the default device, Bluetooth and Wi-Fi Direct name |
| About phone, model number | `ModelNameGetter` reads `ro.hubble.about.model` (= `SM-S948B` for `s26u`). `ro.product.model` and `ro.boot.em.model` are not touched, so the camera, the installer checks and the props hooks still see the real device |
| Software information | artwork at the top of the screen with the Android and One UI versions |

`HUBBLE_ABOUT_DEVICE=real` (in `hubble.local.env`) keeps the base behavior: Galaxy S20+ and the
real SM-G98xx number. `HUBBLE_ABOUT_NAME` / `HUBBLE_ABOUT_MODEL` override the text. Switching to
`real` on an incremental work dir needs SecSettings decoded again (`./hubble.sh clean` or a fresh
build), because the smali change from an earlier `source` build stays.

## Artwork

Replace the files in `overlay/unica/mods/zz_hubble_settings/SecSettings.apk/res/drawable-nodpi/`
with the same names. The owner's art is in place (2026-12-20): banner (fully transparent),
logo and Software information art. `custom_rom_logo` has two versions: `drawable-night-nodpi/`
is the owner's file (white "Hubble", for dark mode) and `drawable-nodpi/` is the same file with
the white letters turned dark grey, because white letters disappear on the light theme once
the banner is transparent. Replace both when the logo changes.

| File | Size (px) | Format | Shown as |
|---|---|---|---|
| `custom_rom_logo.webp` | **1437 × 520** | WebP or PNG with transparency | Logo in the Hubble Settings header, 80 dp tall, centered (`centerInside`). Light content: it sits on the banner |
| `hubble_settings_banner.webp` | **1440 × 600** (2880 × 1200 for more detail) | WebP/PNG, opaque | Header background, full width × 150 dp, `centerCrop`. On a 1440-px-wide screen 150 dp is about 600 px; on narrower resolutions (1080, 720) the sides are cropped. Keep the important part in the center 1440 × 420 |
| `hubble_software_info_art.webp` | **1440 × 640** (9:4) | WebP/PNG, opaque | Top of Software information, full width, height follows the image (`fitCenter` + `adjustViewBounds`). Any width-to-height ratio works; the screen keeps it |
| `sec_ic_settings_unica.xml` (in `res/drawable/`) | 28 × 28 dp vector | Android vector XML (send an SVG) | Settings home icon: a white glyph on a colored circle, like the other Samsung entries. A single-color SVG glyph is enough; it is converted to a vector |

Notes:

- The S20+ screen is 1440 × 3200 at WQHD+ (density ≈ 640 dpi, 4 px per dp) and 1080 × 2400
  at FHD+. Sizes above are for 1440 px, so they stay sharp on both.
- WebP keeps the files small (the current files are 0.1–55 KB). Stay under about 300 KB per file:
  SecSettings loads them on every open.
- Keep text away from the edges of the banner; the corners are cropped on FHD+.

## Setup wizard

Module `overlay/unica/mods/zz_hubble_setupwizard/`, after the base's `unica/mods/setupwizard`.
The first screen's "Welcome!" becomes "Welcome to HubbleROM" in every language of
`SecSetupWizard_Global`. The string is found at build time by its English text (any `<string>`
in `res/values/strings.xml` that reads "Welcome" or "Welcome!"), since its resource name is not
known without the decoded APK. The build log prints the names it changed; if it finds none it
warns and lists candidates, and `HUBBLE_SUW_WELCOME_KEYS` names the strings by hand.
Translations: [hubble/setupwizard/welcome.tsv](../hubble/setupwizard/welcome.tsv) (88 entries,
machine-quality outside pt/en/es; fixes welcome). A language missing there gets English and a
warning.

Status: **untested on the real APK**. Checked against a mock (locale qualifiers such as
`-v34` and `b+sr+Latn`, apostrophe escaping, incremental re-run). If One UI 9.5 draws the
welcome text as an image or animation instead of a string, this module cannot change it; the
build log will show no match.

## README banner

`docs/assets/banner.jpg` (owner's art) is shown at the top of the README.

## Credits

- UN1CA Settings (layout, logo slot, wallpaper background, settings screens): Salvo Giangreco
  and the UN1CA maintainers, through At30c/ShitStockModOrSomething.
- "Show real device model number" (`ModelNameGetter` → `ro.boot.em.model`) is UN1CA's; this
  module points it at a HubbleROM prop instead.
