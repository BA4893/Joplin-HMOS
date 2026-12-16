const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const sqlite = directory => new Promise((resolve, reject) => {
	const sqlite3 = require('sqlite3').verbose();
	const filename = path.join(directory, `joplin-probe-${Date.now()}.sqlite`);
	const db = new sqlite3.Database(filename, error => {
		if (error) return reject(error);
		db.serialize(() => {
			db.run('CREATE TABLE notes (id TEXT PRIMARY KEY, body TEXT)', error => error && reject(error));
			db.run('INSERT INTO notes VALUES (?, ?)', ['port-test', '鸿蒙 Joplin SQLite'], error => error && reject(error));
			db.get('SELECT body FROM notes WHERE id = ?', ['port-test'], (error, row) => {
				if (error) return reject(error);
				try {
					assert.equal(row.body, '鸿蒙 Joplin SQLite');
				} catch (assertion) { return reject(assertion); }
				db.run('CREATE VIRTUAL TABLE notes_fts USING fts4(body)', error => {
					if (error) return reject(error);
					db.run('INSERT INTO notes_fts VALUES (?)', ['Joplin Harmony test'], error => {
						if (error) return reject(error);
						db.get('SELECT count(*) AS count FROM notes_fts WHERE body MATCH ?', ['Harmony'], (error, row) => {
							if (error) return reject(error);
							try { assert.equal(row.count, 1); } catch (assertion) { return reject(assertion); }
							db.loadExtension(require('sqlite-vec').getLoadablePath(), error => {
								if (error) return reject(error);
								db.get('SELECT vec_version() AS version', (error, row) => {
									if (error) return reject(error);
									db.close(error => error ? reject(error) : resolve({ filename, utf8: true, fts4: true, vecVersion: row.version }));
								});
							});
						});
					});
				});
			});
		});
	});
});

const keytar = async () => {
	const keychain = require('keytar');
	const service = 'org.joplin.ohos.probe';
	const account = `test-${Date.now()}`;
	const password = 'Joplin-test-only-鸿蒙';
	await keychain.setPassword(service, account, password);
	try {
		assert.equal(await keychain.getPassword(service, account), password);
	} finally {
		await keychain.deletePassword(service, account);
	}
	return { roundTrip: true };
};

const sharp = async directory => {
	const image = require('sharp');
	const filename = path.join(directory, 'joplin-probe-image.png');
	await image({ create: { width: 32, height: 32, channels: 4, background: '#80aaff' } }).resize(16, 16).png().toFile(filename);
	const metadata = await image(filename).metadata();
	assert.equal(metadata.width, 16);
	assert.equal(metadata.height, 16);
	assert.ok(fs.statSync(filename).size > 0);
	return { width: metadata.width, height: metadata.height, format: metadata.format };
};

module.exports = { sqlite, keytar, sharp };
