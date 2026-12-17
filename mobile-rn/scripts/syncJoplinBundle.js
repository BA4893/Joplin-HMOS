const fs = require('node:fs');
const path = require('node:path');

const source = path.join(__dirname, '..', 'joplin', 'bundle.harmony.js');
const rawfileDir = path.join(
  __dirname,
  '..',
  '..',
  'mobile-entry',
  'src',
  'main',
  'resources',
  'rawfile',
);
const destination = path.join(rawfileDir, 'joplin.bundle.harmony.js');

if (!fs.existsSync(source)) {
  console.error(`Joplin app-mobile bundle not found: ${source}`);
  process.exit(1);
}

/*
 * The community prebuilt bundle treats every Harmony target as a desktop.
 * Make that decision responsive instead:
 *   compact  (<769 vp, or short side <600 vp): mobile single pane + drawer
 *   medium   (>=769 vp, <1025 vp, short side >=600 vp): note list + note
 *   expanded (>=1025 vp, short side >=600 vp): sidebar + note list + note
 * The thresholds follow Joplin's existing lg/xl scale. Keep the patches
 * explicit and fail loudly if a future imported bundle no longer matches.
 */
const layoutBreakpoints = {
  twoPaneMinWidth: 769,
  threePaneMinWidth: 1025,
  minShortSide: 600,
};

const harmonyLayoutPredicate = (minWidth) => {
  return `function(){var w=h.Dimensions.get('window');` +
    `return r(d[48]).default.mobilePlatform()===r(d[48]).MobilePlatform.Harmony` +
    `&&w.width>=${minWidth}&&Math.min(w.width,w.height)>=${layoutBreakpoints.minShortSide}}`;
};

const mobileLayoutPatches = [
  {
    name: 'isHarmonyDesktopLayout()',
    from: 'isHarmonyDesktopLayout=function(){return r(d[48]).default.mobilePlatform()===r(d[48]).MobilePlatform.Harmony&&h.Dimensions.get(\'window\').width>=900}',
    to: `isHarmonyDesktopLayout=${harmonyLayoutPredicate(layoutBreakpoints.twoPaneMinWidth)}`,
  },
  {
    name: 'isHarmonyDesktopMode()',
    from: 'isHarmonyDesktopMode=function(){return r(d[48]).default.mobilePlatform()===r(d[48]).MobilePlatform.Harmony}',
    to: `isHarmonyDesktopMode=${harmonyLayoutPredicate(layoutBreakpoints.threePaneMinWidth)}`,
  },
];

let bundle = fs.readFileSync(source, 'utf8');
for (const patch of mobileLayoutPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} definition in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the mobile-layout patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

/*
 * At the medium tier the root still uses the mobile SideMenu drawer and has
 * no permanent sidebar. The split Notes pane normally hides its menu button
 * because the wide Harmony layout has a permanent sidebar; show it whenever
 * desktopMode is false. Likewise, only auto-close the side menu when the
 * expanded desktop root (with its permanent sidebar) is active.
 */
const menuInteractionPatches = [
  {
    name: 'medium-tier Notes menu button',
    from: 't.createElement(r(d[7]).default,{visible:!0,showSideMenuButton:!1,desktopMode:n.desktopMode,desktopLayout:n.desktopLayout})',
    to: 't.createElement(r(d[7]).default,{visible:!0,showSideMenuButton:!n.desktopMode,desktopMode:n.desktopMode,desktopLayout:n.desktopLayout})',
  },
  {
    name: 'desktop-only sidebar auto-close',
    from: "this.isHarmonyDesktopLayout()&&'Note'!==this.props.routeName&&this.props.showSideMenu&&this.props.dispatch({type:'SIDE_MENU_CLOSE'})",
    to: "this.isHarmonyDesktopMode()&&this.isHarmonyDesktopLayout()&&'Note'!==this.props.routeName&&this.props.showSideMenu&&this.props.dispatch({type:'SIDE_MENU_CLOSE'})",
  },
];

for (const patch of menuInteractionPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the responsive menu patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

/*
 * The community Harmony note screen hides the title row when the title is the
 * same as the first body line. In desktopMode it also compares after stripping
 * a leading list number. Preset notes such as "1. Welcome to Joplin!" match
 * their body heading only through that numeric comparison, so they lose the
 * title row in the expanded tablet/foldable layout while phone/medium retain
 * it. Keep the condition independent of layout mode: exact title/body
 * duplicates remain hidden on every tier, exactly as on phone today.
 */
const titleVisibilityPatches = [
  {
    name: 'shouldHideHarmonyTitle desktopMode clause',
    from: 'return n===s||this.props.desktopMode&&l===s',
    to: 'return n===s',
  },
];

for (const patch of titleVisibilityPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the title visibility patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

/*
 * RNOH measures a Text node's height without its vertical padding but paints
 * with that padding. The Harmony note title inherited paddingTop/Bottom 10
 * from titleTextInput and an explicit lineHeight, so its glyphs were clipped
 * by the title row. Move the vertical spacing to the pressable wrapper and
 * leave the Text with only its lineHeight, which is the measurement the RNOH
 * text node expects. The wrapper is explicitly a row because the title Text
 * inherits flex:1; a default column wrapper otherwise collapses the now
 * unpadded Text to zero height. This keeps the note title visible instead of
 * hiding the row like the community workaround does.
 */
const titleRowPatches = [
  {
    name: 'harmonyTitlePressable style',
    from: 'harmonyTitlePressable:{flex:1}',
    to: 'harmonyTitlePressable:{flex:1,flexDirection:\'row\',alignItems:\'center\',paddingTop:10,paddingBottom:10}',
  },
  {
    name: 'harmonyTitleText style',
    from: 'n.harmonyTitleText=Object.assign(Object.assign({},n.titleTextInput),{lineHeight:Math.round(1.45*t.fontSize)})',
    to: 'n.harmonyTitleText=Object.assign(Object.assign({},n.titleTextInput),{lineHeight:Math.round(1.45*t.fontSize),paddingTop:0,paddingBottom:0})',
  },
];

for (const patch of titleRowPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the title-row patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

/*
 * Joplin's own system-theme listener is driven by React Native's Appearance
 * module. On the HarmonyOS RNOH device that event did not reliably reach the
 * app, so Joplin's active theme and Preferred light theme stayed at their
 * defaults. Read the host's current system color mode through
 * JoplinHarmony.getSystemColorMode(), which the mobile host updates on
 * configuration changes and app foreground. The auto-theme code also keeps
 * Preferred light theme aligned with the system (Dark for dark mode, Light
 * for light mode), matching the desktop HarmonyOS theme behavior.
 */
const themeSyncPatches = [
  {
    name: 'Joplin mobile host theme sync',
    from: `__d((function(g,r,i,a,m,e,d){"use strict";Object.defineProperty(e,"__esModule",{value:!0}),e.onSystemColorSchemeChange=void 0;var t=r(d[0]),u=r(d[1]).default.create('autodetectTheme'),o=null;e.onSystemColorSchemeChange=function(t){o!==t&&(o=t,l())};var l=function(){if(r(d[2]).default.value('themeAutoDetect')){var l=o;u.debug('Autodetecting theme. getColorScheme returns',t.Appearance.getColorScheme(),'and the expected theme is',o),'dark'===l?r(d[2]).default.setValue('theme',r(d[2]).default.value('preferredDarkTheme')):r(d[2]).default.setValue('theme',r(d[2]).default.value('preferredLightTheme'))}else u.info('Theme autodetect disabled, not switching theme to match system.')};e.default=l}),2045,[28,751,770]);`,
    to: `__d((function(g,r,i,a,m,e,d){"use strict";Object.defineProperty(e,"__esModule",{value:!0}),e.onSystemColorSchemeChange=void 0;var t=r(d[0]),u=r(d[1]).default.create('autodetectTheme'),o=null;/* ohos-mobile-theme-sync: host color mode drives Joplin's theme settings. */var h=function(){try{var n=t.NativeModules&&(t.NativeModules.JoplinHarmony||t.NativeModules.HarmonyJoplin||t.NativeModules.JoplinHarmonyNative);if(!n||typeof n.getSystemColorMode!=='function')return null;var v=n.getSystemColorMode();return v==='dark'||v==='light'?v:null}catch(error){return null}};e.onSystemColorSchemeChange=function(n){var v=h();if(v)n=v;o!==n&&(o=n,l())};var l=function(){var n=h();if(n)o=n;if(!r(d[2]).default.value('themeAutoDetect')){u.info('Theme autodetect disabled, not switching theme to match system.');return}var c=o,s=r(d[2]).default,w='dark'===c?2:1;u.debug('Autodetecting theme. host color mode is',c);if(s.value('preferredLightTheme')!==w)s.setValue('preferredLightTheme',w);s.setValue('theme','dark'===c?s.value('preferredDarkTheme'):w)};e.default=l;setInterval((function(){if(o===null)return;if(!r(d[2]).default.value('themeAutoDetect'))return;var n=h();if(n&&n!==o){o=n;l()}}),250)}),2045,[28,751,770]);`,
  },
  {
    name: 'mobile settings screen external theme refresh',
    from: '{key:"UNSAFE_componentWillMount",value:function(){this.setState({settings:this.props.settings})}}',
    to: `{key:"UNSAFE_componentWillMount",value:function(){this.setState({settings:this.props.settings})}},{key:"componentDidUpdate",value:function(e){/* ohos-mobile-theme-screen-sync: reflect host-driven theme settings in the open settings screen. */if(!this.state||!this.state.settings||!this.state.changedSettingKeys||!e.settings||!this.props.settings||e.settings===this.props.settings)return;var t=["theme","preferredLightTheme"],n=Object.assign({},this.state.settings),o=false;for(var i=0;i<t.length;i++){var s=t[i];if(this.state.changedSettingKeys.indexOf(s)>=0)continue;if(n[s]!==this.props.settings[s]){n[s]=this.props.settings[s];o=true}}if(o)this.setState({settings:n})}}`,
  },
];

for (const patch of themeSyncPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the HarmonyOS theme-sync patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

/*
 * The imported Harmony bundle replaces Joplin's Android/iOS QuickActions
 * setup with an "unsupported" stub, so the long-press shortcuts that the
 * mobile app registers are never handled. The mobile shortcuts are now
 * declared as static HarmonyOS shortcuts and their launch Want is queued in
 * the native bridge (JoplinHarmony.consumeShortcutAction). Restore the
 * standard Joplin newNote command path for those queued actions; command
 * service module 2051 is the same one used by Joplin's mobile commands.
 */
const quickActionPatches = [
  {
    name: 'HarmonyOS launcher shortcut handling',
    from: `__d((function(g,r,i,a,m,e,d){var n=r(d[0]);Object.defineProperty(e,"__esModule",{value:!0}),e.default=void 0;var t=n(r(d[1])),u=n(r(d[2])).default.create('setupQuickActions.harmony');e.default=(function(){var n=(0,t.default)((function*(n){return u.info('QuickActions unsupported on HarmonyOS bridge.'),null}));return function(t){return n.apply(this,arguments)}})()}),2564,[1,182,751]);`,
    to: `__d((function(g,r,i,a,m,e,d){"use strict";Object.defineProperty(e,"__esModule",{value:!0}),e.default=void 0;var n=r(d[0]),l=n(r(d[1])).default.create('setupQuickActions.harmony'),c=n(r(d[2])).default,h=r(d[3]).ensureHarmonyMethod;/* ohos-mobile-quick-actions: consume the native launcher-shortcut queue and execute Joplin's own newNote command. */e.default=function(t){var u=function(){try{var a=h('consumeShortcutAction')();if('newNote'!==a&&'newTodo'!==a)return;t({type:'NAV_BACK'}),t({type:'SIDE_MENU_CLOSE'});c.instance().execute('newNote','','newTodo'===a?1:0,{attachFileAction:null}).catch((function(t){l.error('Quick action command failed',t)}))}catch(a){l.error('Quick action command failed',a)}};u();var s=setInterval(u,250);return Promise.resolve({remove:function(){clearInterval(s)}})};}),2564,[1,751,2051,2093]);`,
  },
];

for (const patch of quickActionPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} definition in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the HarmonyOS shortcut patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

/*
 * Root componentDidMount installs the launcher-shortcut listener after several
 * other native-event listeners. If any of those unrelated listeners throws on
 * this device, the shortcut bridge is never started. Start it immediately
 * after Joplin's startup has completed, before those optional listeners.
 */
const quickActionSetupOrderPatches = [
  {
    name: 'HarmonyOS launcher shortcut setup insertion',
    from: `}this.urlOpenListener_=f.Linking.addEventListener('url',this.handleOpenURL_),`,
    to: `}this.quickActionShortcutListener_=yield E.track('root/setupQuickActions',(function(){return(0,r(d[56]).default)(t.props.dispatch)})),this.urlOpenListener_=f.Linking.addEventListener('url',this.handleOpenURL_),`,
  },
  {
    name: 'HarmonyOS launcher shortcut setup removal',
    from: `,(0,r(d[40]).onSystemColorSchemeChange)(f.Appearance.getColorScheme()),this.quickActionShortcutListener_=yield E.track('root/setupQuickActions',(function(){return(0,r(d[56]).default)(t.props.dispatch)})),yield E.track('root/setupNotifications'`,
    to: `,(0,r(d[40]).onSystemColorSchemeChange)(f.Appearance.getColorScheme()),yield E.track('root/setupNotifications'`,
  },
];

for (const patch of quickActionSetupOrderPatches) {
  const occurrences = bundle.split(patch.from).length - 1;
  if (occurrences !== 1) {
    console.error(
      `Expected exactly one ${patch.name} target in ${source}, found ${occurrences}. ` +
      'The upstream Joplin bundle changed; review the HarmonyOS shortcut setup-order patch before syncing.',
    );
    process.exit(1);
  }
  bundle = bundle.replace(patch.from, patch.to);
}

fs.mkdirSync(path.dirname(destination), {recursive: true});
fs.writeFileSync(destination, bundle);
const assets = path.join(__dirname, '..', 'joplin', 'assets');
const fonts = path.join(__dirname, '..', 'joplin', 'fonts');
if (fs.existsSync(assets)) {
  fs.cpSync(assets, path.join(rawfileDir, 'assets'), {recursive: true});
}
if (fs.existsSync(fonts)) {
  fs.cpSync(fonts, path.join(rawfileDir, 'fonts'), {recursive: true});
}
console.log(
  `Synced ${fs.statSync(destination).size} bytes to ` +
  path.relative(process.cwd(), destination) +
  ' (responsive layout, menu, title-visibility, title-row, host theme-sync and launcher-shortcut patches applied)',
);
