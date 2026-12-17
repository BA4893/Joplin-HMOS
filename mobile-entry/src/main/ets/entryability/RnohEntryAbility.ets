import { RNAbility } from '@rnoh/react-native-openharmony';
import { AbilityConstant, Configuration, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { JoplinSystemColorMode } from '../utils/JoplinSystemColorMode';
import { JoplinShortcutActions } from '../utils/JoplinShortcutActions';

const DOMAIN = 0x0000;
const TAG = 'JoplinMobile';
// Joplin's top bar is dark in both its light and dark themes and the app
// always requests light status-bar content, so the immersive window must use
// light glyphs in both system color modes.
const STATUS_BAR_CONTENT_COLOR = '#FFFFFF';

/**
 * HarmonyOS phone/tablet entry. RNAbility owns the RNOH runtime and window.
 * The root view is created by the RNApp component on pages/Index.
 */
export default class RnohEntryAbility extends RNAbility {
  private statusBarWindow: window.Window | undefined = undefined;

  getPagePath(): string {
    return 'pages/Index';
  }

  override onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.recordLauncherShortcut(want);
    super.onCreate(want, launchParam);
    // Do not force a fixed color mode. Keep the application on the system mode
    // and publish it for Joplin's JS theme, because RNOH's Appearance event
    // path did not reliably reach Joplin on the device.
    JoplinSystemColorMode.update(this.context.config.colorMode);
    hilog.info(DOMAIN, TAG, '%{public}s', 'RnohEntryAbility onCreate');
  }

  override onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.recordLauncherShortcut(want);
    super.onNewWant(want, launchParam);
  }

  private recordLauncherShortcut(want: Want): void {
    const action = JoplinShortcutActions.record(want);
    if (action) {
      hilog.info(DOMAIN, TAG, '%{public}s', 'Launcher shortcut queued: ' + action);
    }
  }

  protected override async onWindowSetup(win: window.Window): Promise<void> {
    await super.onWindowSetup(win);
    JoplinSystemColorMode.update(this.context.config.colorMode);
    this.statusBarWindow = win;
    await this.applyStatusBarContentColor(win);
  }

  override onConfigurationUpdate(config: Configuration): void {
    JoplinSystemColorMode.update(config.colorMode);
    super.onConfigurationUpdate(config);
    if (this.statusBarWindow) {
      this.applyStatusBarContentColor(this.statusBarWindow);
    }
  }

  override onForeground(): void {
    super.onForeground();
    JoplinSystemColorMode.update(this.context.config.colorMode);
  }

  private async applyStatusBarContentColor(win: window.Window): Promise<void> {
    try {
      await win.setWindowSystemBarProperties({
        statusBarContentColor: STATUS_BAR_CONTENT_COLOR
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Failed to set status bar content color: %{public}s', JSON.stringify(error));
    }
  }
}
