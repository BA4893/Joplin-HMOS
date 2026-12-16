import ConfigurationConstant from '@ohos.app.ability.ConfigurationConstant';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import LogUtil from './LogUtil';

/**
 * Publishes the HarmonyOS system color mode for the Joplin desktop payload.
 *
 * The Electron nativeTheme bridge has not delivered the HarmonyOS mode to
 * Joplin on this runtime, so the host also writes a small state file. The
 * Joplin main-process bridge reads it for automatic theme detection.
 */
export class JoplinSystemTheme {
  private static readonly TAG = 'JoplinSystemTheme';
  private static readonly FILE_NAME = 'joplin-system-theme.json';

  static publish(context: common.Context, colorMode: ConfigurationConstant.ColorMode | undefined): void {
    if (colorMode !== ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT &&
      colorMode !== ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      return;
    }

    const mode = colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK ? 'dark' : 'light';
    const payload = JSON.stringify({ mode: mode, timestamp: Date.now() });
    const directories: string[] = [];

    const addDirectory = (directory: string): void => {
      if (directory.length > 0 && directories.indexOf(directory) < 0) {
        directories.push(directory);
      }
    };

    try {
      const appFilesDir = context.getApplicationContext().filesDir;
      addDirectory(appFilesDir);
      addDirectory(appFilesDir + '/chromium');
    } catch (error) {
      LogUtil.error(JoplinSystemTheme.TAG, 'Unable to resolve application filesDir: ' + JSON.stringify(error));
    }
    try {
      addDirectory(context.filesDir);
      addDirectory(context.filesDir + '/chromium');
    } catch (error) {
      LogUtil.error(JoplinSystemTheme.TAG, 'Unable to resolve module filesDir: ' + JSON.stringify(error));
    }

    for (const directory of directories) {
      try {
        if (!fileIo.accessSync(directory)) {
          fileIo.mkdirSync(directory, true);
        }
        const destination = directory + '/' + JoplinSystemTheme.FILE_NAME;
        const temporary = destination + '.tmp';
        const file = fileIo.openSync(
          temporary,
          fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC
        );
        try {
          fileIo.writeSync(file.fd, payload);
        } finally {
          fileIo.closeSync(file);
        }
        fileIo.renameSync(temporary, destination);
      } catch (error) {
        LogUtil.error(JoplinSystemTheme.TAG, 'Unable to publish system theme: ' + JSON.stringify(error));
      }
    }
  }
}
