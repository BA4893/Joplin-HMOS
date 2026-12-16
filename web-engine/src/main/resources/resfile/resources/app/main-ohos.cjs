const { app } = require('electron');
const fs = require('node:fs');
const path = require('node:path');

const log = message => {
	try {
		const directory = app.getPath('userData');
		fs.mkdirSync(directory, { recursive: true });
		fs.appendFileSync(path.join(directory, 'ohos-startup.log'), `${new Date().toISOString()} ${message}\n`);
	} catch (error) {
		console.error('Unable to write Joplin OHOS startup log', error);
	}
};
app.commandLine.appendSwitch('remote-debugging-port', '9222');
app.commandLine.appendSwitch('remote-debugging-address', '127.0.0.1');
process.on('uncaughtExceptionMonitor', error => log(error.stack));
app.on('render-process-gone', (_event, contents, details) => log(`renderer ${contents.id}: ${JSON.stringify(details)}`));
app.on('web-contents-created', (_event, contents) => {
	contents.on('console-message', (_event, levelOrDetails, message) => {
		const details = typeof levelOrDetails === 'object' ? levelOrDetails : { level: levelOrDetails, message };
		if ([2, 3, 'warning', 'error'].includes(details.level)) log(`renderer ${contents.id}: ${String(details.message).slice(0, 8000)}`);
	});
	contents.on('did-fail-load', (_event, code, description, url) => log(`renderer ${contents.id} load ${code}: ${description} ${url}`));
});
log(`runtime ${JSON.stringify({ platform: process.platform, arch: process.arch, versions: process.versions })}`);
require('./ohos-shortcuts.cjs')(require('electron').globalShortcut, require('joplin-ohos-native-loader')('joplin_ohos_input.node'), log);
require('./ohos-open-url.cjs')(app, require('electron').BrowserWindow, log);
require('./ohos-open-file.cjs')(app, require('electron').BrowserWindow, require('electron').ipcMain, log);
require('./ohos-system-theme.cjs')(app, log);
require('./main.bundle.js');
