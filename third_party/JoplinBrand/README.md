# Joplin brand assets

The active desktop and mobile launchers and their splash screens use the official
Joplin brand artwork. The source SVGs here are from the Joplin repository at
[commit `20301fdae662c52eae22ba6b2f008e83a00fd5bf`](https://github.com/laurent22/joplin/tree/20301fdae662c52eae22ba6b2f008e83a00fd5bf/Assets)
(Joplin v3.7.24) and follow the
[Joplin brand guidelines](https://joplinapp.org/brand/):

| Source file | Origin in Joplin | SHA-256 |
| --- | --- | --- |
| `JoplinIcon.svg` | `Assets/JoplinIcon.svg` | `4d351caddda982bc8144f4d635e26eabcb3b99aa38295e1c98d43b0dcc0a16df` |
| `logo-text-blue.svg` | `Assets/WebsiteAssets/images/logo-text-blue.svg` | `eca24c5b215c0f9dc46adf57a82ab74e8aba7cd220550c3fc7c2f5304c231d19` |
| `logo-text-white.svg` | `Assets/WebsiteAssets/images/logo-text.svg` | `1a34bde038f84828ed599af6f4227d34a5dadd923919903a6b21d531ff375781` |

Rendered resource images:

- The brandmark was rendered at 1024×1024 and installed as `app_icon.png` in
  `AppScope`, `desktop-entry` and `mobile-entry`. SHA-256:
  `5130eb9ad189f0a73ab71aec88bcee3ec7237f2004833d186fd882fd6711ced5`.
- The blue-text lockup was rendered at 640×215 and installed as
  `startIcon.png` in both entries. It is shown on the bright (`#FFFFFF`)
  start-window background. SHA-256:
  `9b500bde85f2babc3980ecc3a13a25640610fbc563ba2cb8433e597b85e62775`.
- The white-text lockup was rendered at 640×209 and installed as
  `dark/media/startIcon.png` in both entries. It is shown on the dark
  (`#1D2024`) start-window background. SHA-256:
  `929b7c8dddbc4b913d2f7cd9a72af6ec3a97376e38e8b2476eb628fcf6ed21a9`.

The PNGs were rendered with librsvg/Cairo from the project's Electron runtime
libraries; no logo artwork was redrawn. The active entries use the brandmark
for the app icon and the lockup for the main splash screen. The archived native
prototype under `prototype/native-arkui` retains its neutral placeholder art.

The Joplin name and logo remain Joplin project branding. This repository is an
independent port, not an official Joplin release and not endorsed by the Joplin
project; see [docs/CREDITS.md](../../docs/CREDITS.md).
