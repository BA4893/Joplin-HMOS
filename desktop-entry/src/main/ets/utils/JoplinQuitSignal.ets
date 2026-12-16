import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';

/**
 * Publishes a dock/system-tray Quit request for the Joplin Electron process.
 *
 * The ability stage must not force HarmonyOS termination while Electron is
 * already running Joplin's quit flow: that creates two shutdown paths and makes
 * the app exit abnormally. Instead, the Electron main-process bridge consumes
 * this marker and calls Joplin's normal quit method. The stage then cancels
 * the OS pre-close and Joplin exits on its own.
 */
export class JoplinQuitSignal {
  private static readonly FILE_NAME = 'joplin-quit-request.json';

  static request(context: common.Context): boolean {
    const payload = JSON.stringify({ id: Date.now() });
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
      console.error('JoplinQuitSignal: unable to resolve application filesDir: ' + JSON.stringify(error));
    }
    try {
      addDirectory(context.filesDir);
      addDirectory(context.filesDir + '/chromium');
    } catch (error) {
      console.error('JoplinQuitSignal: unable to resolve module filesDir: ' + JSON.stringify(error));
    }

    let written = false;
    for (const directory of directories) {
      try {
        if (!fileIo.accessSync(directory)) {
          fileIo.mkdirSync(directory, true);
        }
        const destination = directory + '/' + JoplinQuitSignal.FILE_NAME;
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
        written = true;
      } catch (error) {
        console.error('JoplinQuitSignal: unable to publish quit request: ' + JSON.stringify(error));
      }
    }
    return written;
  }
}
