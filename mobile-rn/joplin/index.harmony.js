// HarmonyOS/RNOH entrypoint. Keep this close to index.js so the mobile app
// starts through the same Root component and shared startup tasks.

import './utils/initReact';
import './utils/polyfills';

import Root from './root';
import { AppRegistry, LogBox } from 'react-native';

LogBox.ignoreLogs([
	'Require cycle: node_modules/react-native-',
	'Require cycle: node_modules\\react-native-',
	'Warning: componentWillReceiveProps has been renamed',
	'Warning: componentWillUpdate has been renamed',
	'Warning: componentWillMount has been renamed',
]);

AppRegistry.registerComponent('Joplin', () => Root);

global.process.nextTick = setImmediate;
