'use strict';

const fs = require('node:fs');
const path = require('node:path');

const THEME_FILE = 'joplin-system-theme.json';
const QUIT_REQUEST_FILE = 'joplin-quit-request.json';
const POLL_INTERVAL_MS = 250;

module.exports = (app, log) => {
	const safeLog = message => {
		try {
			log(message);
		} catch (error) {
			console.error(message);
		}
	};

	let nativeTheme = null;
	try {
		nativeTheme = require('electron').nativeTheme || null;
	} catch (error) {
		safeLog(`HarmonyOS theme: Electron nativeTheme is unavailable: ${error.message}`);
	}

	const candidates = [];
	const quitCandidates = [];
	const seenDirectories = new Set();
	const addDirectory = directory => {
		if (typeof directory !== 'string' || directory.length === 0) return;
		const resolved = path.resolve(directory);
		if (seenDirectories.has(resolved)) return;
		seenDirectories.add(resolved);
		candidates.push(path.join(resolved, THEME_FILE));
		quitCandidates.push(path.join(resolved, QUIT_REQUEST_FILE));
	};

	try {
		const userData = app.getPath('userData');
		let current = userData;
		for (let depth = 0; depth < 3 && current; depth++) {
			addDirectory(current);
			addDirectory(path.join(current, 'chromium'));
			const parent = path.dirname(current);
			if (parent === current) break;
			current = parent;
		}
	} catch (error) {
		safeLog(`HarmonyOS theme: unable to resolve userData: ${error.message}`);
	}
	// The ArkTS host writes to the application and module files directories
	// below. The runtime may expose the Electron userData directory with or
	// without the Chromium subdirectory, so read all known locations and use
	// the newest valid state file.
	addDirectory('/data/storage/el2/base/files');
	addDirectory('/data/storage/el2/base/files/chromium');
	addDirectory('/data/storage/el2/base/haps/desktop_entry/files');
	addDirectory('/data/storage/el2/base/haps/desktop_entry/files/chromium');

	const readQuitRequestIds = () => {
		const ids = new Set();
		for (const file of quitCandidates) {
			try {
				const stat = fs.statSync(file);
				if (!stat.isFile() || stat.size > 4096) continue;
				const value = JSON.parse(fs.readFileSync(file, 'utf8'));
				if (value && typeof value.id === 'number' && Number.isFinite(value.id)) {
					ids.add(value.id);
				}
			} catch (error) {
				// No quit request has been published to this directory.
			}
		}
		return ids;
	};

	// Ignore markers left by an earlier Electron process. A marker that appears
	// after this snapshot is a new dock/system-tray Quit request for this run.
	const seenQuitRequestIds = readQuitRequestIds();
	let quitRequested = false;

	const requestJoplinQuit = quitIds => {
		const bridge = globalThis.joplinBridge;
		if (!bridge || typeof bridge.electronApp !== 'function') return false;
		const joplin = bridge.electronApp();
		if (!joplin || typeof joplin.quit !== 'function') return false;

		for (const id of quitIds) seenQuitRequestIds.add(id);
		quitRequested = true;
		safeLog('HarmonyOS quit request: invoking Joplin quit flow');
		try {
			joplin.quit();
		} catch (error) {
			safeLog(`HarmonyOS quit request: Joplin quit failed: ${error && error.message ? error.message : error}`);
			// The wrapper was present but its own shutdown failed. Finish
			// closing Electron instead of leaving the canceled pre-close hung.
			try {
				app.quit();
			} catch (fallbackError) {
				safeLog(`HarmonyOS quit request: Electron app.quit failed: ${fallbackError && fallbackError.message ? fallbackError.message : fallbackError}`);
			}
		}
		return true;
	};

	const listeners = [];
	let currentMode = null;
	let patchedBridge = null;

	const readMode = () => {
		let newest = null;
		for (const file of candidates) {
			try {
				const stat = fs.statSync(file);
				if (!stat.isFile() || stat.size > 4096) continue;
				const value = JSON.parse(fs.readFileSync(file, 'utf8'));
				if (!value || (value.mode !== 'dark' && value.mode !== 'light')) continue;
				if (!newest || stat.mtimeMs > newest.mtimeMs) {
					newest = { mode: value.mode, mtimeMs: stat.mtimeMs };
				}
			} catch (error) {
				// The host may not have published the state yet.
			}
		}
		return newest ? newest.mode : null;
	};

	const applyMode = mode => {
		currentMode = mode;
		if (!nativeTheme) {
			try {
				nativeTheme = require('electron').nativeTheme || null;
			} catch (error) {
				// No Electron nativeTheme in this process.
			}
		}
		if (nativeTheme) {
			try {
				if (nativeTheme.themeSource !== mode) nativeTheme.themeSource = mode;
			} catch (error) {
				safeLog(`HarmonyOS theme: unable to set Electron nativeTheme.themeSource: ${error.message}`);
			}
		}
		// Joplin sets BrowserWindow.backgroundColor only when the window is
		// created. On HarmonyOS that background is visible behind the native
		// menu strip, so keep existing windows in sync when the mode changes.
		const backgroundColor = mode === 'dark' ? '#333' : '#fff';
		const windows = [];
		try {
			const electron = require('electron');
			const BrowserWindow = electron.BrowserWindow;
			if (BrowserWindow && typeof BrowserWindow.getAllWindows === 'function') {
				windows.push(...BrowserWindow.getAllWindows());
			}
		} catch (error) {
			safeLog(`HarmonyOS theme: unable to enumerate BrowserWindows: ${error.message}`);
		}
		for (const window of windows) {
			try {
				if (typeof window.isDestroyed === 'function' && window.isDestroyed()) continue;
				window.setBackgroundColor(backgroundColor);
			} catch (error) {
				safeLog(`HarmonyOS theme: unable to update window background: ${error.message}`);
			}
		}
	};

	const invokeListener = listener => {
		try {
			const result = listener();
			if (result && typeof result.then === 'function') {
				result.catch(error => safeLog(`HarmonyOS theme listener failed: ${error.message || error}`));
			}
		} catch (error) {
			safeLog(`HarmonyOS theme listener failed: ${error.message || error}`);
		}
	};

	const notifyListeners = () => {
		for (const listener of listeners.slice()) {
			invokeListener(listener);
		}
	};

	const patchBridge = () => {
		const bridge = globalThis.joplinBridge;
		if (!bridge || bridge === patchedBridge) return;
		patchedBridge = bridge;

		const originalShouldUseDarkColors = typeof bridge.shouldUseDarkColors === 'function'
			? bridge.shouldUseDarkColors.bind(bridge) : null;
		const originalAddEventListener = typeof bridge.addEventListener === 'function'
			? bridge.addEventListener.bind(bridge) : null;

		try {
			bridge.shouldUseDarkColors = () => {
				if (!currentMode) currentMode = readMode();
				if (currentMode === 'dark') return true;
				if (currentMode === 'light') return false;
				if (originalShouldUseDarkColors) {
					try {
						return Boolean(originalShouldUseDarkColors());
					} catch (error) {
						safeLog(`HarmonyOS theme: nativeTheme shouldUseDarkColors failed: ${error.message}`);
					}
				}
				return false;
			};

			bridge.addEventListener = (name, fn) => {
				if (name !== 'nativeThemeUpdated') {
					if (originalAddEventListener) return originalAddEventListener(name, fn);
					throw new Error(`Unsupported event: ${name}`);
				}
				if (typeof fn !== 'function') return;
				listeners.push(fn);
				if (originalAddEventListener) {
					try {
						originalAddEventListener(name, fn);
					} catch (error) {
						safeLog(`HarmonyOS theme: unable to register nativeTheme listener: ${error.message}`);
					}
				}
				// Guarantee one automatic-theme pass after renderer startup even
				// if the initial settings dispatch happened before the bridge
				// understood the HarmonyOS color mode.
				const initialSync = setTimeout(() => invokeListener(fn), 500);
				if (typeof initialSync.unref === 'function') initialSync.unref();
			};
		} catch (error) {
			safeLog(`HarmonyOS theme: unable to patch Joplin bridge: ${error.message}`);
		}
	};

	const initialMode = readMode();
	if (initialMode) {
		applyMode(initialMode);
	}
	patchBridge();
	app.on('browser-window-created', (_event, window) => {
		if (currentMode) applyMode(currentMode);
		try {
			if (window && typeof window.setBackgroundColor === 'function' &&
				!(typeof window.isDestroyed === 'function' && window.isDestroyed())) {
				window.setBackgroundColor(currentMode === 'dark' ? '#333' : '#fff');
			}
		} catch (error) {
			safeLog(`HarmonyOS theme: unable to update new window background: ${error.message}`);
		}
		patchBridge();
	});
	if (typeof app.whenReady === 'function') {
		app.whenReady().then(() => {
			if (currentMode) applyMode(currentMode);
		});
	}

	const timer = setInterval(() => {
		const mode = readMode();
		if (mode && mode !== currentMode) {
			applyMode(mode);
			safeLog(`HarmonyOS system theme changed to ${mode}`);
			notifyListeners();
		}

		if (!quitRequested) {
			const quitIds = readQuitRequestIds();
			const newQuitIds = [];
			for (const id of quitIds) {
				if (!seenQuitRequestIds.has(id)) newQuitIds.push(id);
			}
			if (newQuitIds.length > 0) {
				requestJoplinQuit(newQuitIds);
			}
		}
	}, POLL_INTERVAL_MS);
	if (typeof timer.unref === 'function') timer.unref();

	app.on('will-quit', () => clearInterval(timer));
	safeLog(`HarmonyOS system theme bridge ready (mode: ${currentMode || 'unknown'})`);
};
