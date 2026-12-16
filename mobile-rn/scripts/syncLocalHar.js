#!/usr/bin/env node
/*
 * Restore the RNOH debug/source HAR used by mobile-entry.
 *
 * The HAR is larger than GitHub's 100 MB file limit, so it is not stored in
 * the repository. It is already inside the pinned RNOH npm package, so
 * `npm install` restores it here and verifies the pinned digest.
 */
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const PROJECT_ROOT = path.resolve(__dirname, '..', '..');
const SOURCE = path.join(
  PROJECT_ROOT,
  'mobile-rn',
  'node_modules',
  '@react-native-oh',
  'react-native-harmony',
  'react_native_openharmony.har',
);
const DESTINATION = path.join(
  PROJECT_ROOT,
  'mobile-entry',
  'local-har',
  'react-native-openharmony-0.82.30.har',
);
const EXPECTED_SHA256 =
  'cac2b5d1b9ce7d306079218931db12489aaceb240002c9c32e6c13185c577011';

function sha256(filePath) {
  return crypto.createHash('sha256').update(fs.readFileSync(filePath)).digest('hex');
}

function isExpected(filePath) {
  return fs.existsSync(filePath) && sha256(filePath) === EXPECTED_SHA256;
}

if (isExpected(DESTINATION)) {
  console.log('RNOH debug HAR already present.');
  process.exit(0);
}

if (!fs.existsSync(SOURCE)) {
  console.error(
    'RNOH debug HAR is missing. Run `npm install` in mobile-rn and then ' +
      '`npm run sync:local-har`.',
  );
  process.exit(1);
}

if (!isExpected(SOURCE)) {
  console.error(
    'The installed RNOH debug HAR does not match the pinned digest. ' +
      'Check that @react-native-oh/react-native-harmony is version 0.82.30.',
  );
  process.exit(1);
}

fs.mkdirSync(path.dirname(DESTINATION), {recursive: true});
const temporary = `${DESTINATION}.tmp`;
try {
  fs.copyFileSync(SOURCE, temporary);
  if (sha256(temporary) !== EXPECTED_SHA256) {
    throw new Error('copied HAR digest mismatch');
  }
  fs.renameSync(temporary, DESTINATION);
} catch (error) {
  fs.rmSync(temporary, {force: true});
  console.error(`Could not restore the RNOH debug HAR: ${error.message}`);
  process.exit(1);
}

console.log(`Restored RNOH debug HAR: ${path.relative(PROJECT_ROOT, DESTINATION)}`);
