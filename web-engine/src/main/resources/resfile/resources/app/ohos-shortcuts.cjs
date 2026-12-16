const keyCodes = { Enter: 2054, Escape: 2070, Esc: 2070, Space: 2050, Tab: 2049, Backspace: 2055, Delete: 2071, Up: 2012, Down: 2013, Left: 2014, Right: 2015, Home: 2081, End: 2082, PageUp: 2068, PageDown: 2069 };
for (let i = 0; i < 26; i++) keyCodes[String.fromCharCode(65 + i)] = 2017 + i;
for (let i = 0; i < 10; i++) keyCodes[String(i)] = 2000 + i;
for (let i = 1; i <= 12; i++) keyCodes[`F${i}`] = 2089 + i;

const parse = accelerator => {
	if (typeof accelerator !== 'string') return null;
	const parts = accelerator.split('+');
	const finalKey = Object.entries(keyCodes).find(([key]) => key.toLowerCase() === parts.at(-1).toLowerCase())?.[1];
	const modifiers = { control: 2072, ctrl: 2072, commandorcontrol: 2072, cmdorctrl: 2072, alt: 2045, shift: 2047 };
	const preKeys = parts.slice(0, -1).map(key => modifiers[key.toLowerCase()]);
	if (!finalKey || !preKeys.length || preKeys.some(key => !key) || new Set(preKeys).size !== preKeys.length) return null;
	preKeys.sort((a, b) => a - b);
	return { preKeys, finalKey, key: `${preKeys.join(',')}:${finalKey}` };
};

module.exports = (globalShortcut, native, log) => {
	const subscriptions = new Map();
	const original = Object.fromEntries(['register', 'unregister', 'unregisterAll', 'isRegistered'].map(key => [key, globalShortcut[key].bind(globalShortcut)]));
	globalShortcut.register = (accelerator, callback) => {
		const keys = parse(accelerator);
		if (keys && subscriptions.has(keys.key)) return false;
		if (original.register(accelerator, callback)) return true;
		if (!keys || typeof callback !== 'function') return false;
		const result = native.register(keys.preKeys, keys.finalKey, callback);
		if (result.code !== 0) { log(`InputKit hotkey registration failed: ${result.code}`); return false; }
		subscriptions.set(keys.key, result.id);
		return true;
	};
	globalShortcut.isRegistered = accelerator => {
		const keys = parse(accelerator);
		return !!(keys && subscriptions.has(keys.key)) || original.isRegistered(accelerator);
	};
	globalShortcut.unregister = accelerator => {
		const keys = parse(accelerator);
		if (keys && subscriptions.has(keys.key)) {
			native.unregister(subscriptions.get(keys.key));
			subscriptions.delete(keys.key);
		} else original.unregister(accelerator);
	};
	globalShortcut.unregisterAll = () => {
		for (const id of subscriptions.values()) native.unregister(id);
		subscriptions.clear();
		original.unregisterAll();
	};
};
module.exports.parse = parse;
