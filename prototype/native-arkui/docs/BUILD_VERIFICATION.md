# Build verification

## Result

| Field | Value |
| --- | --- |
| Date | 2026-12-15 |
| Project | Joplin HarmonyOS workspace |
| Toolchain | HarmonyOS CLI toolchain, Hvigor **7.26.15** |
| SDK | HarmonyOS 26.0.1 (`sdk/default`, API 26.0.1.130) |
| Node | v24.18.1 bundled with the CLI toolchain |
| ArkTS result | **0 errors**; one informational SysCap warning for `TextAreaController` |
| Package result | **BUILD SUCCESSFUL** in an identical copy with signing removed |
| HAP | `entry/build/default/outputs/default/entry-default-unsigned.hap`, **1,303,795 bytes**, 59 files |
| Signing | The live workspace has a DevEco-generated local signing configuration; `SignHap` cannot read `~/.ohos/config` inside this sandbox (`EPERM`) |
| Static checks | 32 `.ets` files, **0 errors, 0 warnings** |
| Logic checks | Seed, parser, auto-link and edit tests on mirrored TypeScript copies: **all passed** |

## Compiler and package output

The live workspace's `CompileArkTS` and `PackageHap` tasks succeed. At the time
of this archived build, the workspace's `build-profile.json5` contained a
signing configuration created by DevEco Studio for this workstation; that
material has since been removed from the public tree. The CLI sandbox could
not read the material under `~/.ohos/config`, so `SignHap` failed there:

```
> hvigor ERROR: Failed :entry:default@SignHap...
EPERM: operation not permitted, scandir '$HOME/.ohos/config/material'
```

This is a sandbox permission boundary, not a source or packaging failure. To
verify the complete compile/package path independently, the exact same sources
were copied to a temporary directory, `signingConfigs` was set to `[]` in that
copy, and a clean build was run:

```
> hvigor Finished :entry:default@CompileArkTS... after 7 s 975 ms
> hvigor Finished :entry:default@PackageHap... after ...
> hvigor WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured...
> hvigor BUILD SUCCESSFUL in 12 s 490 ms
33 tasks in total: 33 executed, 0 up-to-date
```

The resulting HAP was copied back to the workspace output path. Use DevEco
Studio's signing flow to produce an installable build; do not commit the
machine-specific signing material or passwords.

The command setup in this sandbox was:

```bash
CLT=/data/service/hnp/hmos-clt.org/hmos-clt_1.0.0
MODCACHE=/data/storage/el2/base/haps/entry/files/tmp/hvigor_node_modules
mkdir -p "$MODCACHE/@ohos"
ln -sfn "$CLT/hvigor/hvigor" "$MODCACHE/@ohos/hvigor"
ln -sfn "$CLT/hvigor/hvigor-ohos-plugin" "$MODCACHE/@ohos/hvigor-ohos-plugin"

export NODE_PATH="$MODCACHE"
export PATH="$CLT/node/bin:$CLT/ohpm/bin:$PATH"
export DEVECO_SDK_HOME="$CLT/sdk"
node "$CLT/hvigor/hvigor/bin/hvigor.js" --no-daemon assembleHap
```

The `NODE_PATH` shim only lets the toolchain's bundled Hvigor plugins resolve
for the project `hvigorfile.ts`; it is not a project dependency or committed
artifact.

The packaged HAP contains `module.json` with
`deviceTypes: ["phone","tablet","2in1"]`, `ets/modules.abc`, the resource
index, the neutral layered launcher art and start icon, the two demo poster
images and all 46 SVG icons. It contains no Joplin logo asset, no RNOH runtime,
no JavaScript bundle and no upstream Joplin source code. The generated app icon
is a note sheet on a slate gradient.

## Static checks

```bash
python3 tools/check_app.py
# Checked 32 .ets files
# 0 errors, 0 warnings
```

The checker validates balanced delimiters, relative imports and exported
symbols, unused imports, struct `build()` methods, `$rawfile`/`$r` targets,
icon registry/file consistency, literal icon references, device types, ability
and page manifests, and forbidden ArkTS constructs. Static checks complement,
rather than replace, the Hvigor compile.

## Logic checks

The pure files `MarkdownParser.ets`, `MarkdownEditing.ets`, `SeedData.ets` and
`Models.ets` were copied to `.ts` in a temporary directory and executed with
the toolchain's Node 24:

```bash
node --experimental-transform-types test.ts
```

All checks passed:

- 33 seed notes; `Joplin Notes` = 8, `Notes 3` = 6, `Notes 4` = 5, `Vault` =
  14; tag counts `ideas` 1, `introduction` 1, `joplin` 2, `learning` 1,
  `productivity` 1, `tutorial` 4, `working` 1, `zettelkasten` 1;
- `Vault`'s descending order begins with "Joplin in Joplin" and has 14 notes;
  the selected note's local timestamp is 15/12/2022 21:39 and its tags are
  `joplin`, `learning`;
- the selected note parses into heading → paragraph → heading → bullet list →
  heading → bullet list with the internal links intact;
- a bare `https://www.joplinapp.org` becomes a link segment;
- checkbox line toggling, bold wrapping and heading append commands.

The `*.ts` copies were test-only mirrors; the application compiles the `.ets`
originals.

## Not verified here

1. **Signed install and launch** — signing material exists on the workstation
   but is not readable by this sandbox; there is no usable `hdc` in the DSH
   shell. The delivered HAP is unsigned and uninstalled.
2. **Runtime visual/layout pass** — screenshots, fonts, emoji fallback, touch
   targets, keyboard insets, window resize/orientation and the phone/tablet/
   2-in-1 breakpoints have only been reviewed statically. The reference desktop
   proportions were used for the shell geometry but cannot be pixel-compared
   without a run. The Windows menu strip and its drop-down/focus actions have
   compiled but have not been opened or clicked on a device.
3. **ArkData Preferences round-trip** — the store uses the API-26
   `getPreferencesSync`/`putSync`/`flushSync` path, but the sandbox reset/relaunch
   cycle was not exercised.
4. **External browser hand-off** and real device dialogs were not exercised.
5. **The two-entry Electron + RNOH port plan** in
   [JOPLIN_PORT_PLAN.md](JOPLIN_PORT_PLAN.md) is architecture only; no
   Electron or RN runtime is built or tested by this repository yet.

To close these gaps, open the project in DevEco Studio, configure signing, run
on a 2-in-1, a phone and a tablet, and exercise the matrix in
`docs/ARCHITECTURE.md` (split/source/preview layouts, create/edit/checklist/tag/
search/delete, menu actions, relaunch, rotate, resize, background/foreground).
