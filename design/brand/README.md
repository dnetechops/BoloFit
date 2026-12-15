# BoloFit brand

**Mark:** a lowercase **b** (for *Bolo*, "speak") whose bowl is a speech bubble holding a voice wave.
**Wordmark:** Plus Jakarta Sans ExtraBold, "Bolo" in ink `#0B1B14`, "Fit" in primary `#0E9F6E`.
**Gradient:** `#22C58B → #0A7F58` (135°). Accent `#FF8A3D`. Full palette: `colors/palette.json`.

| File | Use |
|---|---|
| `logo/bolofit-logo.svg` / `.png` | Horizontal lockup (font embedded) |
| `logo/bolofit-mark.svg` / `.png` | Mark on light backgrounds |
| `logo/bolofit-mark-white.svg` | Mark on green or dark backgrounds (wave knocked out) |
| `app-icon/app_icon_master.svg` / `.png` | iOS / store icon, 1024, full bleed (stores apply the mask) |
| `app-icon/app_icon_foreground.*`, `app_icon_background.*` | Android adaptive icon layers |
| `app-icon/app_icon_monochrome.png` | Android 13+ themed icon |
| `splash/splash_logo.png` | Native and in-app splash (white mark, 288 px) |
| `fonts/` | Plus Jakarta Sans (OFL 1.1), latin + latin-ext |

## Updating
1. Edit the SVGs, export PNGs at the sizes above (transparent where noted).
2. Copy the PNGs into `apps/mobile/assets/branding/`, then in `apps/mobile`:
   `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`,
   then revert the `project.pbxproj` change.
3. Web: `apps/api/public/favicon.svg|ico`, `images/apple-touch-icon.png`, `images/icon-{192,512}.png`,
   `images/og-image.png` (1200×630), and the inline mark in `resources/views/site/partials/mark.blade.php`.
