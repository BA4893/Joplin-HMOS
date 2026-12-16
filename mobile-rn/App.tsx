import React from 'react';
import {NativeModules, StyleSheet, Text, View} from 'react-native';

type JoplinHarmonyConstants = {
  bundleIdentifier?: string;
  cacheDirectoryPath?: string;
};

type JoplinHarmonyBridge = {
  getConstants?: () => JoplinHarmonyConstants;
};

function getBridgeStatus(): {label: string; detail: string} {
  const bridge = NativeModules.JoplinHarmony as JoplinHarmonyBridge | undefined;
  if (!bridge || typeof bridge.getConstants !== 'function') {
    return {
      label: 'JoplinHarmony bridge: missing',
      detail: 'The native module is not registered.',
    };
  }
  try {
    const constants = bridge.getConstants();
    return {
      label: 'JoplinHarmony bridge: linked',
      detail: `bundle: ${constants.bundleIdentifier ?? 'unknown'}`,
    };
  } catch (error) {
    return {
      label: 'JoplinHarmony bridge: error',
      detail: String(error),
    };
  }
}

const bridgeStatus = getBridgeStatus();

function App() {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>Joplin for HarmonyOS</Text>
      <Text style={styles.subtitle}>React Native + RNOH mobile spike</Text>
      <Text style={styles.detail}>RN 0.82.1 · RNOH 0.82.30 · ContentSlot surface</Text>
      <Text style={styles.bridge}>{bridgeStatus.label}</Text>
      <Text style={styles.bridgeDetail}>{bridgeStatus.detail}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    backgroundColor: '#FFFFFF',
    padding: 24,
  },
  title: {
    fontSize: 30,
    fontWeight: 'bold',
    color: '#202124',
    marginBottom: 8,
  },
  subtitle: {
    fontSize: 18,
    color: '#303236',
    marginBottom: 24,
  },
  detail: {
    fontSize: 13,
    color: '#8B9098',
  },
  bridge: {
    fontSize: 13,
    fontWeight: 'bold',
    color: '#303236',
    marginTop: 28,
  },
  bridgeDetail: {
    fontSize: 11,
    color: '#8B9098',
    marginTop: 4,
  },
});

export default App;
