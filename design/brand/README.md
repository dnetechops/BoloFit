# BoloFit brand (M30, from the DNE brand kit)

**Tagline:** Your Health. Your Voice. Your Journey.
**Mark:** speech bubble (voice) + heartbeat (health) + leaf (nutrition). Dark variant uses a white heartbeat
(the kit's navy-on-navy heartbeat disappears on dark backgrounds).
**Wordmark:** Plus Jakarta Sans ExtraBold, "Bolo" in Deep Navy, "Fit" in Teal. Body text: Inter.

## Colours (official, no others)
Deep Navy `#153746` · Dark Navy `#102B38` · Teal `#19B6A4` · Lime `#B9DE72` · Coral `#FF806B` · Off White `#F6F8F4` ·
White · Light Teal `#E4F7F3` · Pale Green `#EFF7DF` · Light Coral `#FFEAE5` · Secondary text `#647782` · Border `#E2EAE7`.
Gradients: Teal → Deep Navy (hero, voice), Teal → Lime (progress). Source of truth: `colors/palette.json`
(`brand`, `light`, `dark`; dark tints = brand colours over navy at 25–30 %).

**Contrast rules (WCAG AA):** white on teal, teal text on white and coral text all fail. So: teal buttons carry
Deep Navy text; links and text buttons are navy; coral is only for borders, icons and tinted containers; alert
text is navy at weight 600.

| Path | Use |
|---|---|
| `logo/bolofit-logo(-dark).svg/.png` | Horizontal lockup (fonts embedded), light / dark backgrounds |
| `logo/bolofit-mark(-dark,-mono).svg` | Mark alone |
| `app-icon/app_icon_*` | 1024 master (navy, full bleed), Android adaptive layers, monochrome |
| `splash/splash_logo.*` | Native splash mark (on Deep Navy) |
| `icons/*.svg` | 24 px, 1.8 stroke line icons (kit's 20, `vitamins`/`blood-pressure`/`nutrition` redrawn, `home`/`profile` added) |

## Updating
1. Edit the SVGs. Export PNGs at the sizes above (headless Chromium renders them exactly).
2. App icons/splash: copy PNGs into `apps/mobile/assets/branding/`, run `dart run flutter_launcher_icons` and
   `dart run flutter_native_splash:create`, then revert the `project.pbxproj` change.
3. Icon font: `icons/*.svg` → `apps/mobile/assets/fonts/BrandIcons.ttf` + `lib/app/brand_icons.g.dart`
   (strokes outlined with `picosvg`, glyphs built with `fonttools`, codepoints from U+E000 in name order).
   Web icons are inlined in `apps/api/resources/views/site/partials/icon.blade.php`.
4. Fonts: Plus Jakarta Sans 600/700/800 + Inter 400/500/600 (OFL 1.1), static, latin + latin-ext subsets, in
   `apps/mobile/assets/fonts/`; web woff2 in `apps/api/public/fonts/`.
5. Web: `public/favicon.svg|ico`, `images/apple-touch-icon.png`, `images/icon-{192,512}.png`,
   `images/og-image.png` (1200×630), and `site/partials/{mark,logo}.blade.php`.
