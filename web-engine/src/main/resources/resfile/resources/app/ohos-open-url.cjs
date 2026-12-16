const fs = require('node:fs');
const path = require('node:path');

module.exports = (app, BrowserWindow, log) => {
	const directory = app.getPath('userData');
	const filename = 'joplin-open-url.json';
	const eventFile = path.join(directory, filename);
	fs.mkdirSync(directory, { recursive: true });
	let seen = '';
	let pending;
	const dispatch = () => {
		if (!pending || !BrowserWindow.getAllWindows().some(win => !win.webContents.isLoadingMainFrame())) return;
		const url = pending;
		pending = undefined;
		app.emit('open-url', { preventDefault() {} }, url);
	};
	const receive = (initial = false) => {
		try {
			if (!fs.existsSync(eventFile) || fs.statSync(eventFile).size > 8192) return;
			const event = JSON.parse(fs.readFileSync(eventFile, 'utf8'));
			if (event.nonce === seen || Math.abs(Date.now() - event.timestamp) > 60000) return;
			const url = new URL(event.url);
			if (url.protocol !== 'joplin:' || url.hostname !== 'x-callback-url' || !['/openNote', '/openFolder', '/openTag'].includes(url.pathname) || !/^[a-f0-9]{32}$/.test(url.searchParams.get('id') || '')) return;
			seen = event.nonce;
			fs.unlinkSync(eventFile);
			if (initial) { if (!process.argv.includes(url.href)) process.argv.push(url.href); return; }
			pending = url.href;
			dispatch();
		} catch (error) { log(`Unable to deliver HarmonyOS link: ${error.message}`); }
	};
	const watcher = fs.watch(directory, (_event, file) => { if (String(file) === filename) receive(); });
	receive(true);
	watcher.on('error', error => log(`HarmonyOS link watcher: ${error.message}`));
	app.on('browser-window-created', (_event, window) => window.webContents.on('did-finish-load', dispatch));
	app.on('will-quit', () => watcher.close());
};
