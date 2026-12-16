const fs = require('node:fs');
const path = require('node:path');

module.exports = (app, BrowserWindow, ipcMain, log) => {
	const directory = app.getPath('userData');
	const filename = 'joplin-open-file.json';
	const eventFile = path.join(directory, filename);
	fs.mkdirSync(directory, { recursive: true });
	let readyContents;
	const pending = [];
	const seen = new Set();
	const dispatch = () => {
		if (!readyContents || readyContents.isDestroyed() || readyContents.isLoadingMainFrame()) return;
		const window = BrowserWindow.fromWebContents(readyContents);
		if (!window) return;
		while (pending.length) {
			const event = pending.shift();
			readyContents.send(event.error ? 'ohos-open-markdown-error' : 'ohos-open-markdown', event.error || event.path);
		}
		if (window.isMinimized()) window.restore();
		window.show();
		window.focus();
	};
	const receive = () => {
		try {
			if (!fs.existsSync(eventFile) || fs.statSync(eventFile).size > 8192) return;
			const event = JSON.parse(fs.readFileSync(eventFile, 'utf8'));
			if (typeof event.nonce !== 'string' || typeof event.timestamp !== 'number' || seen.has(event.nonce)
				|| Math.abs(Date.now() - event.timestamp) > 60000) return;
			const validPath = typeof event.path === 'string' && path.isAbsolute(event.path)
				&& !event.path.includes('\0') && /\.(md|markdown)$/i.test(event.path);
			const validError = typeof event.error === 'string' && event.error.length > 0 && event.error.length <= 2048;
			if (!validPath && !validError) return;
			seen.add(event.nonce);
			if (seen.size > 64) seen.delete(seen.values().next().value);
			pending.push(validError ? { error: event.error } : { path: event.path });
			fs.unlinkSync(eventFile);
			dispatch();
		} catch (error) { log(`Unable to receive HarmonyOS Markdown file: ${error.message}`); }
	};
	const onReady = event => {
		if (!event.sender.getURL().startsWith('file:') || !event.sender.getURL().endsWith('/app/index.html')
			|| !BrowserWindow.fromWebContents(event.sender)) return;
		readyContents = event.sender;
		if (readyContents.isLoadingMainFrame()) readyContents.once('did-finish-load', dispatch);
		dispatch();
	};
	ipcMain.on('ohos-markdown-ready', onReady);
	const watcher = fs.watch(directory, (_event, file) => { if (String(file) === filename) receive(); });
	watcher.on('error', error => log(`HarmonyOS Markdown watcher: ${error.message}`));
	receive();
	app.on('will-quit', () => { watcher.close(); ipcMain.removeListener('ohos-markdown-ready', onReady); });
};
