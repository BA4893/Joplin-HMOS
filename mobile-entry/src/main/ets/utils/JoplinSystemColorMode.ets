import { ConfigurationConstant } from '@kit.AbilityKit';

/**
 * Holds the latest system light/dark mode for the RNOH Joplin bridge.
 *
 * The Joplin renderer's own Appearance path did not reliably receive the
 * system mode on device, so the mobile host also publishes the current
 * Configuration.colorMode through JoplinHarmony.getSystemColorMode(). Joplin
 * polls that method and synchronizes its theme settings, including
 * Preferred light theme.
 */
export class JoplinSystemColorMode {
  private static mode: string = 'unspecified';

  static colorModeToString(colorMode: ConfigurationConstant.ColorMode | undefined): string {
    if (colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      return 'dark';
    }
    if (colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT) {
      return 'light';
    }
    return 'unspecified';
  }

  static update(colorMode: ConfigurationConstant.ColorMode | undefined): void {
    const mode = JoplinSystemColorMode.colorModeToString(colorMode);
    if (mode !== 'unspecified') {
      JoplinSystemColorMode.mode = mode;
    }
  }

  static get(): string {
    return JoplinSystemColorMode.mode;
  }
}
