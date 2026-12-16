import { fileIo, fileUri } from '@kit.CoreFileKit';

// Read the granted URI before the provider permission expires. Node cannot
// consume a provider URI by stripping its scheme or authority.
export class JoplinFileAccess {
  static isMarkdown(uri: string): boolean {
    try {
      return uri.startsWith('file://') && /\.(md|markdown)$/i.test(new fileUri.FileUri(uri).path);
    } catch (_) {
      return false;
    }
  }

  static stageMarkdown(context: Context, uri: string): string {
    const originalPath = new fileUri.FileUri(uri).path;
    const name = originalPath.slice(originalPath.lastIndexOf('/') + 1);
    if (!/\.(md|markdown)$/i.test(name)) throw new Error('Unsupported Markdown file');
    const root = context.getApplicationContext().filesDir + '/chromium/joplin-imports';
    const directory = root + '/' + Date.now().toString(16) + '-' + Math.random().toString(16).slice(2);
    fileIo.mkdirSync(directory, true);
    const destination = directory + '/' + name;
    const metadataPath = destination + '.source.json';
    try {
      const source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        fileIo.copyFileSync(source.fd, destination);
        fileIo.utimes(destination, fileIo.statSync(source.fd).mtime * 1000);
      } finally {
        fileIo.closeSync(source);
      }
      const metadata = fileIo.openSync(metadataPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
      try {
        fileIo.writeSync(metadata.fd, JSON.stringify({ originalPath: originalPath }));
      } finally {
        fileIo.closeSync(metadata);
      }
      return destination;
    } catch (error) {
      if (fileIo.accessSync(metadataPath)) fileIo.unlinkSync(metadataPath);
      if (fileIo.accessSync(destination)) fileIo.unlinkSync(destination);
      fileIo.rmdirSync(directory);
      throw error as Error;
    }
  }
}
