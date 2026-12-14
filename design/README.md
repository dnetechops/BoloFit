# Design assets (source files)

Master files live here. Exported, app-ready files go to `apps/mobile/assets/`.

| Folder | What goes in | Spec |
|---|---|---|
| `brand/logo/` | Logo SVG + PNG (full, mark only, mono) | SVG master; PNG @1x/2x/3x |
| `brand/app-icon/` | App icon master | 1024×1024 PNG, no transparency (iOS); Android adaptive: 432×432 foreground + background |
| `brand/splash/` | Splash logo + background colour | Centered mark, ~288×288 safe area |
| `brand/colors/` | `palette.json` (primary, secondary, success, warning, error, neutrals) | Light + dark |
| `ui/` | Figma exports, screen mockups | — |
| `store-listing/screenshots/` | Play + App Store screenshots | iPhone 6.9" 1320×2868, Android 1080×1920+ |
| `store-listing/feature-graphic/` | Play Store feature graphic | 1024×500 |

Generate app icons and splash screens from these with `flutter_launcher_icons` and `flutter_native_splash`.
