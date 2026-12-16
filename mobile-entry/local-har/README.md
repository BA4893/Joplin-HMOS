# Local RNOH and native-package HARs

These packages are pinned locally so the host builds reproduce the dependency
set used by the Joplin integration:

| File | Package | Version | Origin | License |
| --- | --- | --- | --- | --- |
| `react-native-openharmony-0.82.30.har` | `@rnoh/react-native-openharmony` | 0.82.30 | Debug/source HAR from the `@react-native-oh/react-native-harmony@0.82.30` npm package | MIT |
| `ffrt-1.1.5.har` | `@ppd/ffrt` | 1.1.5 | OHPM package | Apache-2.0 |
| `clipboard.har` | `@react-native-ohos/clipboard` | 1.16.3 | `@react-native-ohos/clipboard@1.16.3` npm package | ISC |
| `device_info.har` | `@react-native-ohos/react-native-device-info` | 14.0.6 | matching npm package | MIT |
| `document_picker.har` | `@react-native-ohos/react-native-document-picker` | 9.2.2 | matching npm package | MIT |
| `file_viewer.har` | `@react-native-ohos/react-native-file-viewer` | 2.2.0 | matching npm package | Apache-2.0 |
| `image_picker.har` | `@react-native-ohos/react-native-image-picker` | 8.2.3 | matching npm package | MIT |
| `inappbrowser.har` | `@react-native-ohos/react-native-inappbrowser-reborn` | 3.8.0 | matching npm package | MIT |
| `netinfo.har` | `@react-native-ohos/netinfo` | 11.1.2 | matching npm package | Apache-2.0 |
| `permissions.har` | `@react-native-ohos/react-native-permissions` | 4.1.3 | matching npm package | Apache-2.0 |
| `react_native_share.har` | `@react-native-ohos/react-native-share` | 12.1.1-1 | matching npm package | Apache-2.0 |
| `rn_localize.har` | `@react-native-ohos/react-native-localize` | 3.6.2 | matching npm package | MIT |
| `rn_webview.har` | `@react-native-ohos/react-native-webview` | 13.16.1 | matching npm package | Apache-2.0 |
| `safe_area.har` | `@react-native-ohos/react-native-safe-area-context` | 5.6.3 | matching npm package | ISC |
| `sqlite_storage.har` | `@react-native-ohos/react-native-sqlite-storage` | 6.1.1 | matching npm package | MIT |
| `svg.har` | `@react-native-ohos/react-native-svg` | 15.13.0 | matching npm package | MIT |
| `zipArchive_package.har` | `@react-native-ohos/react-native-zip-archive` | 7.1.0 | matching npm package | ISC |

The RNOH debug/source HAR is larger than GitHub's 100 MB file limit and is not
stored in Git. `npm install` in `mobile-rn` restores it in this directory via
`scripts/syncLocalHar.js`, and verifies the SHA-256 below. Run
`npm run sync:local-har` manually if install scripts were skipped.

The native-package npm packages (installed under `mobile-rn/node_modules`)
also supply the C++ source trees consumed by the host CMake build. The npm
packages' HAR files carry stale relative `@rnoh/react-native-openharmony`
file paths, so the **project-root** `oh-package.json5` overrides that package
to the local RNOH 0.82.30 HAR.

SHA-256:

```text
e15b52c3826488aefd71b17d932b0e0f308be1ace71f9a92a6da0149f1ba6ff9  ffrt-1.1.5.har
cac2b5d1b9ce7d306079218931db12489aaceb240002c9c32e6c13185c577011  react-native-openharmony-0.82.30.har
b4bd511a44f7b0091d2e8842c248a05e38327e04169cdee7d462d3158e40bc16  clipboard.har
650e65538062ef0bc475d5b8ac0001341af421f6b57c6bc27762cf2dbf860165  device_info.har
26669cdce670dc60fd758d4eb7f1ddebeada87333c6fe32bfa8aea79071a23bf  document_picker.har
a5155743cb47d0435b656504d940519ceef67eea0a0fbc39be473dd5399b7c00  file_viewer.har
f8488c8d3610cc439f5a336a615e3a86aea5b19231f36113a7b94c1be944923d  image_picker.har
0f9c7caf6813e176bd7141a0b5a5cd9b174714efb1afbcac58a4e7d8a7abac95  inappbrowser.har
fe3b61ee1ac2ced8aa2280a59ebed3b2eacab0c241f45878120e2229cd8924fc  netinfo.har
d1dbf559ef8e526f37365d3c703d192fe07ff512f3b3f2902eae62f3e63ef594  permissions.har
d52fd432a672a54409dfe8d81223857389ddf8b16d08c5cfdab97f136ede8558  react_native_share.har
a8e29acc723dfde8d4a659cb637634dff626f7ea567d3ab321e5b4379ce74ed8  rn_localize.har
683cee44281038a4679296eae727ee09fc0f27a0629e8dd6c781d3af4cfd71ad  rn_webview.har
70ca1b5da5608f1682735b773a0d2ebff9b92e8cdb6db5a76c11215a6db3157f  safe_area.har
c4966f55bfe3f15fd96c0eb8d4773675fb8160e1cef10ae78ad426a6e343e968  sqlite_storage.har
98685927573df4ab8c1662e2f590d2d5377ff3eb80126ce6f49c1a69b48c0e00  svg.har
6572796d032da7ba9aae564db4209f17e63dc5a68e435a89feb637612107ddaa  zipArchive_package.har
```

The debug RNOH HAR contains the RNOH/React Native C++ sources needed by the
host's `externalNativeOptions` build. The release HAR shipped in the npm
package contains prebuilt libraries and no C++ sources; it is not used by this
setup.
