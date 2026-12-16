# Credits and third-party assets

## Joplin

Joplin is created by Laurent Cozic and its contributors and is distributed
under **AGPL-3.0-or-later**. The upstream project is
<https://github.com/laurent22/joplin>; the architecture specification used in
[JOPLIN_PORT_PLAN.md](JOPLIN_PORT_PLAN.md) is
<https://joplinapp.org/help/dev/spec/architecture/>.

This HarmonyOS prototype is an independent native ArkUI implementation. It
does not include Joplin's JavaScript/TypeScript source code, SQLite schema or
sync engine. The Joplin name is used to identify the compatibility target.

**No Joplin logo is used in the app or as a launcher/splash asset.** The
launcher and splash images are generated note-sheet artwork
(`tools/generate_app_icon.py`), and the rail, editor, loading view and tablet
rail draw no logo. The app label and window title remain "Joplin" so the port
is recognisable. The supplied reference captures under `docs/` include the
upstream Windows titlebar icon for comparison only.

## Reference images and demo media

| Asset | Source | Use here |
| --- | --- | --- |
| Joplin desktop target | Supplied by the requester | `docs/reference-joplin-desktop.png`, used only as the visual target for layout, notebook/tag content and the split editor |
| Joplin Windows desktop menu reference | Supplied by the requester | `docs/reference-joplin-desktop-windows.jpg`, used to match the in-window File/Edit/View/Go/Notebook/Note/Tools/Help menu strip |
| Joplin home-page marketing capture | [`Assets/WebsiteAssets/images/home-top-img-2x.png`](https://github.com/laurent22/joplin/blob/dev/Assets/WebsiteAssets/images/home-top-img-2x.png) | The optional piano/vinyl image-insert posters under `entry/src/main/resources/rawfile/media` are crops from its editor preview |
| Joplin desktop layout and sample notes | Joplin application | The layout, notebook/tag counts, "Joplin in Joplin" note and other sample titles are recreated as plain seed data for visual fidelity; no Joplin runtime or source files are included |

The supplied desktop screenshot is a design target, not a runtime capture of
this build. The poster crops are only inserted if the user picks them from the
image dialog; replace them with your own licensed images before distributing a
product. The piano/vinyl crops still contain their original photographic
content, which is credited to the Joplin project and its upstream license.

This project is not an official Joplin release and is not endorsed by the
upstream project.

## Material Symbols icons

The 46 outline SVG icons in `entry/src/main/resources/rawfile/icons` are from
[Google Material Design Icons](https://github.com/google/material-design-icons)
(Material Symbols outlined, 24 px). They are licensed under the **Apache
License 2.0**. The license text is included at
[`third_party/MaterialIcons-LICENSE.txt`](../third_party/MaterialIcons-LICENSE.txt).

Icons are rendered through `components/AppIcon.ets` and registered in
`components/IconAssets.ets`; `tools/check_app.py` keeps the registry and files
in sync.

## License of this port

The source in this repository is licensed under **AGPL-3.0-or-later**; see
[`LICENSE`](../LICENSE). Redistributed builds must include the corresponding
source and notices and preserve the upstream Joplin attribution and this
project's third-party notices.
