// Ported from OpenHarmonyPCDeveloper/ohos_joplin (AGPL-3.0-or-later).
// Adapted to the Joplin HarmonyOS project's RNOH 0.82 / API 26 host.

import type common from '@ohos.app.ability.common';
import wantConstant from '@ohos.app.ability.wantConstant';
import deviceInfo from '@ohos.deviceInfo';
import fs from '@ohos.file.fs';
import fileUri from '@ohos.file.fileuri';
import picker from '@ohos.file.picker';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import util from '@ohos.util';
import type Want from '@ohos.app.ability.Want';
import audio from '@ohos.multimedia.audio';
import { abilityAccessCtrl, bundleManager } from '@kit.AbilityKit';
import type { BusinessError } from '@kit.BasicServicesKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { speechRecognizer } from '@kit.CoreSpeechKit';
import { http } from '@kit.NetworkKit';
import { relationalStore } from '@kit.ArkData';
import { UITurboModule, UITurboModuleContext } from '@rnoh/react-native-openharmony/ts';
import { JoplinHarmonyTextPromptService } from './JoplinHarmonyTextPromptService';
import { JoplinSystemColorMode } from '../utils/JoplinSystemColorMode';
import { JoplinShortcutActions } from '../utils/JoplinShortcutActions';

interface HarmonyConstants {
	appVersion: string;
	bundleIdentifier: string;
	appDirectoryPath: string;
	cacheDirectoryPath: string;
	externalDirectoryPath: string;
	platformArch: string;
	osVersion: string;
	platformVersion: string;
	webViewVersion: string;
}

interface EmptyObject {}

interface OpenUrlWant {
	action: string;
	uri: string;
}

interface FetchBlobOptions {
	path?: string;
	overwrite?: boolean;
	method?: string;
	headers?: Object;
	timeout?: number;
}

interface FetchBlobResult {
	ok: boolean;
	path: string;
	status: number;
	headers: Object | null;
	bodyText: string;
}

interface UploadBlobOptions {
	path?: string;
	method?: string;
	headers?: Object;
	timeout?: number;
}

interface UploadBlobResult {
	ok: boolean;
	data: string;
	status: number;
	headers: Object | null;
	bodyText: string;
}

interface NetworkInfoOptions {
	reachabilityUrl?: string;
}

interface NetworkInfoResult {
	type: string;
	isConnectionExpensive: boolean;
	isInternetReachable: boolean;
	reachabilityStatus?: number;
}

interface SqlExecResult {
	rows: Object[];
	insertId?: number;
}

interface HarmonyStat {
	path: string;
	size: number;
	mtime: number;
	birthtime: number;
	isDirectory: boolean;
}

interface HarmonyFileHandle {
	id: string;
	path: string;
	offset: number;
	size: number;
}

interface RemoveOptions {
	recursive?: boolean;
}

interface ReadDirStatsOptions {
	recursive?: boolean;
}

interface FileAtPathResult {
	uri: string;
	name: string;
}

interface PickDocumentOptions {
	multiple?: boolean;
	preferCamera?: boolean;
	mediaType?: string;
}

interface PickDocumentResult {
	type: string;
	mime: string;
	uri: string;
	fileName: string;
	name: string;
	sourceUri: string;
}

interface BiometricResult {
	success: boolean;
	error?: string;
}

interface BiometricSensorInfo {
	hasHardware: boolean;
	supportedSensors: string[];
}

interface SpeechRecognitionResultLike {
	result?: string;
	isLast?: boolean;
	isFinal?: boolean;
}

interface RsaKeyPairResult {
	publicKey: string;
	privateKey: string;
	keySizeBits: number;
}

interface CryptoOptions {
	cipherAlgorithm: string;
	authTagLength: number;
	digestAlgorithm: string;
	keyLength: number;
	associatedDataBase64?: string;
	iterationCount: number;
}

interface CryptoEncryptionResult {
	salt: string;
	iv: string;
	ct: string;
}

interface HttpResponse {
	result: string | Object | ArrayBuffer;
	responseCode: number;
	header: Object | null;
}

type SqlParam = string | number | boolean | null | Uint8Array;

const pathJoin = (base: string, child: string): string => {
	if (base.endsWith('/')) return `${base}${child}`;
	return `${base}/${child}`;
};

export default class JoplinHarmonyModule extends UITurboModule {
	public static readonly NAME = 'JoplinHarmony';
	public static readonly RANDOM_VALUES_NAME = 'RNGetRandomValues';

	private abilityContext: common.UIAbilityContext;
	private appDirectoryPath: string;
	private cacheDirectoryPath: string;
	private externalDirectoryPath: string;
	private databaseIdSequence: number = 1;
	private databases: Map<string, relationalStore.RdbStore> = new Map();
	private base64Helper: util.Base64Helper = new util.Base64Helper();
	private speechEngine: speechRecognizer.SpeechRecognitionEngine | null = null;
	private speechCapturer: audio.AudioCapturer | null = null;
	private speechSessionId: string = '';
	private speechRunning: boolean = false;
	private speechResolve: ((text: string) => void) | null = null;
	private speechReject: ((error: Error) => void) | null = null;
	private speechResults: string[] = [];

	constructor(ctx: UITurboModuleContext, abilityContext: common.UIAbilityContext) {
		super(ctx);
		this.abilityContext = abilityContext;
		this.appDirectoryPath = pathJoin(this.abilityContext.filesDir, 'joplin');
		this.cacheDirectoryPath = pathJoin(this.abilityContext.cacheDir, 'joplin');
		this.externalDirectoryPath = this.abilityContext.filesDir;
		this.ensureBaseDirectories();
	}

	addListener(_eventName: string): void {}

	removeListeners(_count: number): void {}

	getConstants(): HarmonyConstants {
		return {
			appVersion: '3.7.0',
			bundleIdentifier: this.abilityContext.abilityInfo.bundleName,
			appDirectoryPath: this.appDirectoryPath,
			cacheDirectoryPath: this.cacheDirectoryPath,
			externalDirectoryPath: this.externalDirectoryPath,
			platformArch: deviceInfo.abiList,
			osVersion: deviceInfo.osFullName,
			platformVersion: `${deviceInfo.sdkApiVersion}`,
			webViewVersion: '',
		};
	}

	getSystemColorMode(): string {
		const mode = JoplinSystemColorMode.get();
		if (mode === 'dark' || mode === 'light') {
			return mode;
		}
		return JoplinSystemColorMode.colorModeToString(this.abilityContext.config.colorMode);
	}

	consumeShortcutAction(): string {
		return JoplinShortcutActions.consume();
	}

	async randomBytes(count: number): Promise<number[]> {
		return this.bytesToNumberArray(await this.generateRandomBytes(count));
	}

	getRandomBase64(byteLength: number): string {
		return this.bytesToBase64(this.generateRandomBytesSync(byteLength));
	}

	async cryptoDigest(algorithm: string, dataBase64: string): Promise<string> {
		const output = await this.digestBytes(this.harmonyDigestAlgorithm(algorithm), this.base64ToBytes(dataBase64));
		return this.bytesToBase64(output);
	}

	async cryptoEncrypt(password: string, saltBase64: string, dataBase64: string, options: CryptoOptions): Promise<CryptoEncryptionResult> {
		const iv = await this.generateRandomBytes(12);
		const plaintext = this.base64ToBytes(dataBase64);
		const key = await this.deriveAesKey(password, this.base64ToBytes(saltBase64), options);
		const params = this.gcmParamsSpec(iv, this.cryptoAssociatedData(options), new Uint8Array(this.cryptoAuthTagLength(options)));
		const cipher = cryptoFramework.createCipher(this.aesGcmTransformation(options.cipherAlgorithm));
		await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
		const encrypted = await cipher.doFinal({ data: plaintext });

		return {
			salt: saltBase64,
			iv: this.bytesToBase64(iv),
			ct: this.bytesToBase64(encrypted.data),
		};
	}

	async cryptoDecrypt(password: string, data: CryptoEncryptionResult, options: CryptoOptions): Promise<string> {
		const authTagLength = this.cryptoAuthTagLength(options);
		const ciphertextWithTag = this.base64ToBytes(data.ct);
		if (ciphertextWithTag.length < authTagLength) {
			throw new Error('Ciphertext is shorter than the AES-GCM authentication tag.');
		}

		const ciphertextLength = ciphertextWithTag.length - authTagLength;
		const ciphertext = ciphertextWithTag.subarray(0, ciphertextLength);
		const authTag = ciphertextWithTag.subarray(ciphertextLength);
		const key = await this.deriveAesKey(password, this.base64ToBytes(data.salt), options);
		const params = this.gcmParamsSpec(this.base64ToBytes(data.iv), this.cryptoAssociatedData(options), authTag);
		const cipher = cryptoFramework.createCipher(this.aesGcmTransformation(options.cipherAlgorithm));
		await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
		const output = await cipher.doFinal({ data: ciphertext });

		return this.bytesToBase64(output.data);
	}

	async rsaGenerateKeyPair(algorithm: string, keySizeBits: number): Promise<RsaKeyPairResult> {
		console.info(`JoplinHarmony.rsaGenerateKeyPair: generating ${keySizeBits}-bit key for ${algorithm}`);
		const keyPair = await this.generateRsaKeyPair(keySizeBits);
		console.info(`JoplinHarmony.rsaGenerateKeyPair: generated ${keySizeBits}-bit key`);

		return {
			publicKey: keyPair.pubKey.getEncodedPem('X509'),
			privateKey: keyPair.priKey.getEncodedPem('PKCS8'),
			keySizeBits,
		};
	}

	async rsaEncrypt(algorithm: string, plaintextBase64: string, publicKey: string, keySizeBits: number): Promise<string> {
		const keyPair = await this.convertRsaPemKey(publicKey, null, keySizeBits);
		const cipher = cryptoFramework.createCipher(this.rsaCipherTransformation(algorithm, keySizeBits));
		await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, keyPair.pubKey, null);
		const output = await cipher.doFinal({ data: this.base64ToBytes(plaintextBase64) });
		return this.bytesToBase64(output.data);
	}

	async rsaDecrypt(algorithm: string, ciphertextBase64: string, privateKey: string, keySizeBits: number): Promise<string> {
		const keyPair = await this.convertRsaPemKey(null, privateKey, keySizeBits);
		const cipher = cryptoFramework.createCipher(this.rsaCipherTransformation(algorithm, keySizeBits));
		await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, keyPair.priKey, null);
		const output = await cipher.doFinal({ data: this.base64ToBytes(ciphertextBase64) });
		return this.bytesToBase64(output.data);
	}

	async openUrl(url: string): Promise<void> {
		const want: OpenUrlWant = {
			action: 'ohos.want.action.viewData',
			uri: url,
		};
		await this.abilityContext.startAbility(want);
	}

	async openAuthUrl(url: string, _redirectUrl: string): Promise<string> {
		await this.openUrl(url);
		throw new Error('JoplinHarmony.openAuthUrl redirect capture is not implemented on HarmonyOS yet.');
	}

	restartApp(): void {}

	promptForText(title: string, initialValue?: string): Promise<string | null> {
		console.info(`JoplinHarmony.promptForText: opening ${title}`);
		return JoplinHarmonyTextPromptService.prompt(title, initialValue ?? '');
	}

	async fetchBlob(url: string, options: FetchBlobOptions): Promise<FetchBlobResult> {
		const targetPath = options.path ?? '';
		if (!targetPath) throw new Error('fetchBlob: target file path is missing');

		const overwrite = options.overwrite !== false;
		if (!overwrite && fs.accessSync(targetPath)) {
			return {
				ok: true,
				path: targetPath,
				status: 200,
				headers: null,
				bodyText: '',
			};
		}

		const method = (options.method ?? 'GET').toUpperCase();
		const header: Object | undefined = options.headers;
		const requestOptions: http.HttpRequestOptions = {
			method: this.httpMethod(method),
			header,
			expectDataType: http.HttpDataType.ARRAY_BUFFER,
			readTimeout: options.timeout ?? 120000,
			connectTimeout: options.timeout ?? 120000,
			usingCache: false,
			maxLimit: 100 * 1024 * 1024,
		};
		const response = await this.httpRequest(url, requestOptions);

		this.ensureParentDirectory(targetPath);
		await this.fsWriteFile(targetPath, this.bytesToBase64(this.responseBodyToBytes(response.result)), 'base64');

		return {
			ok: response.responseCode < 400,
			path: targetPath,
			status: response.responseCode,
			headers: response.header,
			bodyText: '',
		};
	}

	async uploadBlob(url: string, options: UploadBlobOptions): Promise<UploadBlobResult> {
		const sourcePath = options.path ?? '';
		if (!sourcePath) throw new Error('uploadBlob: source file path is missing');

		const method = (options.method ?? 'POST').toUpperCase();
		const header: Object | undefined = options.headers;
		const requestOptions: http.HttpRequestOptions = {
			method: this.httpMethod(method),
			header,
			extraData: this.readFileBytes(sourcePath).buffer,
			expectDataType: http.HttpDataType.STRING,
			readTimeout: options.timeout ?? 120000,
			connectTimeout: options.timeout ?? 120000,
			usingCache: false,
			maxLimit: 100 * 1024 * 1024,
		};
		const response = await this.httpRequest(url, requestOptions);
		const bodyText = this.responseBodyToText(response.result);

		return {
			ok: response.responseCode < 400,
			data: bodyText,
			status: response.responseCode,
			headers: response.header,
			bodyText,
		};
	}

	async networkInfo(options: NetworkInfoOptions): Promise<NetworkInfoResult> {
		const reachabilityUrl = options.reachabilityUrl ?? '';
		if (reachabilityUrl) {
			try {
				const response = await this.httpRequest(reachabilityUrl, {
					method: http.RequestMethod.GET,
					expectDataType: http.HttpDataType.STRING,
					readTimeout: 10000,
					connectTimeout: 10000,
					usingCache: false,
				});
				return {
					type: 'unknown',
					isConnectionExpensive: false,
					isInternetReachable: response.responseCode < 500,
					reachabilityStatus: response.responseCode,
				};
			} catch (error) {
				return {
					type: 'none',
					isConnectionExpensive: false,
					isInternetReachable: false,
				};
			}
		}

		return {
			type: 'unknown',
			isConnectionExpensive: false,
			isInternetReachable: true,
		};
	}

	async webViewInjectJavaScript(_instanceId: string, _script: string): Promise<void> {}

	async webViewPostMessage(_instanceId: string, _message: string): Promise<void> {}

	async sqliteOpen(name: string): Promise<string> {
		const store = await relationalStore.getRdbStore(this.abilityContext, {
			name,
			securityLevel: relationalStore.SecurityLevel.S3,
		});
		const dbId = `db_${this.databaseIdSequence++}`;
		this.databases.set(dbId, store);
		return dbId;
	}

	async sqliteDelete(name: string): Promise<void> {
		for (const entry of this.databases.entries()) {
			const dbId = entry[0];
			const store = entry[1];
			try {
				await store.close();
			} catch (error) {}
			this.databases.delete(dbId);
		}
		await relationalStore.deleteRdbStore(this.abilityContext, name);
	}

	async sqliteExec(dbId: string, sql: string, params?: Object[]): Promise<SqlExecResult> {
		const store = this.requireDatabase(dbId);
		const sqlParams = this.sqlParams(params);
		const queryType = this.sqlQueryType(sql);
		try {
			if (queryType === 'BEGIN') {
				store.beginTransaction();
				return { rows: [] };
			}
			if (queryType === 'COMMIT') {
				store.commit();
				return { rows: [] };
			}
			if (queryType === 'ROLLBACK') {
				store.rollBack();
				return { rows: [] };
			}

			const result = await store.execute(sql, sqlParams);
			if (this.isInsertSql(sql)) {
				return {
					rows: [],
					insertId: typeof result === 'number' ? result : undefined,
				};
			}
		} catch (error) {
			throw this.sqliteErrorWithContext('execute', sql, sqlParams, error);
		}

		return {
			rows: [],
		};
	}

	async sqliteSelectOne(dbId: string, sql: string, params?: Object[]): Promise<Object | null> {
		const rows = await this.sqliteSelectAll(dbId, sql, params);
		return rows.length ? rows[0] : null;
	}

	async sqliteSelectAll(dbId: string, sql: string, params?: Object[]): Promise<Object[]> {
		const store = this.requireDatabase(dbId);
		const sqlParams = this.sqlParams(params);
		let resultSet: relationalStore.ResultSet;
		try {
			resultSet = await store.querySql(sql, sqlParams);
		} catch (error) {
			throw this.sqliteErrorWithContext('query', sql, sqlParams, error);
		}
		const rows: Object[] = [];

		try {
			while (resultSet.goToNextRow()) {
				rows.push(resultSet.getRow());
			}
		} finally {
			resultSet.close();
		}

		return rows;
	}

	async fsAppendFile(path: string, content: string, encoding: string): Promise<void> {
		this.ensureParentDirectory(path);
		const data = this.fileContentToBytes(content, encoding);
		const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
		try {
			const stat = fs.statSync(path);
			this.writeBytesToFile(file.fd, data, stat.size);
		} finally {
			fs.closeSync(file);
		}
	}

	async fsWriteFile(path: string, content: string, encoding: string): Promise<void> {
		this.ensureParentDirectory(path);
		const data = this.fileContentToBytes(content, encoding);
		const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
		try {
			fs.truncateSync(file.fd, 0);
			this.writeBytesToFile(file.fd, data);
		} finally {
			fs.closeSync(file);
		}
	}

	async fsReadFile(path: string, encoding: string): Promise<string> {
		const stat = fs.statSync(path);
		const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
		try {
			const buffer = new ArrayBuffer(stat.size);
			fs.readSync(file.fd, buffer);
			const bytes = new Uint8Array(buffer);
			if (encoding === 'base64') return this.bytesToBase64(bytes);
			return this.bytesToString(bytes);
		} finally {
			fs.closeSync(file);
		}
	}

	async fsCopy(source: string, dest: string): Promise<void> {
		this.ensureParentDirectory(dest);
		fs.copyFileSync(source, dest);
	}

	async fsMove(source: string, dest: string): Promise<void> {
		await this.fsCopy(source, dest);
		fs.unlinkSync(source);
	}

	async fsRename(source: string, dest: string): Promise<void> {
		this.ensureParentDirectory(dest);
		fs.renameSync(source, dest);
	}

	async fsUnlink(path: string): Promise<void> {
		fs.unlinkSync(path);
	}

	async fsRemove(path: string, options?: RemoveOptions): Promise<void> {
		if (!fs.accessSync(path)) return;
		const stat = fs.statSync(path);
		if (stat.isDirectory()) {
			const recursive = options?.recursive !== false;
			this.removeDirectory(path, recursive);
		} else {
			fs.unlinkSync(path);
		}
	}

	async fsMkdir(path: string): Promise<void> {
		this.ensureDirectory(path);
	}

	async fsStat(path: string): Promise<HarmonyStat | null> {
		if (!fs.accessSync(path)) return null;
		return this.statToHarmonyStat(path, fs.statSync(path));
	}

	async fsReadDirStats(path: string, options?: ReadDirStatsOptions): Promise<HarmonyStat[]> {
		const recursive = options?.recursive === true;
		const output: HarmonyStat[] = [];
		this.collectReadDirStats(path, '', recursive, output);
		return output;
	}

	async fsExists(path: string): Promise<boolean> {
		return fs.accessSync(path);
	}

	async fsMd5File(path: string): Promise<string> {
		return this.bytesToHex(await this.digestBytes('MD5', this.readFileBytes(path)));
	}

	async fsOpen(path: string, mode: string): Promise<HarmonyFileHandle> {
		const openMode = mode.includes('w') ? fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY : fs.OpenMode.READ_ONLY;
		const file = fs.openSync(path, openMode);
		const stat = fs.statSync(path);
		return {
			id: `${file.fd}`,
			path,
			offset: 0,
			size: stat.size,
		};
	}

	async fsReadFileChunk(handle: HarmonyFileHandle, length: number, encoding: string): Promise<string | null> {
		const offset = handle.offset;
		const file = fs.openSync(handle.path, fs.OpenMode.READ_ONLY);
		try {
			const buffer = new ArrayBuffer(length);
			const bytesRead = fs.readSync(file.fd, buffer, {
				offset,
				length,
			});
			if (bytesRead <= 0) return null;
			handle.offset = offset + bytesRead;
			const bytes = new Uint8Array(buffer.slice(0, bytesRead));
			return encoding === 'base64' ? this.bytesToBase64(bytes) : this.bytesToString(bytes);
		} finally {
			fs.closeSync(file);
		}
	}

	async fsClose(_handle: HarmonyFileHandle): Promise<void> {}

	async fsTarExtract(_options: Object): Promise<void> {
		throw new Error('JoplinHarmony.fsTarExtract is not implemented on HarmonyOS yet.');
	}

	async fsTarCreate(_options: Object, _filePaths: string[]): Promise<void> {
		throw new Error('JoplinHarmony.fsTarCreate is not implemented on HarmonyOS yet.');
	}

	async fsZipExtract(_source: string, _target: string): Promise<void> {
		throw new Error('JoplinHarmony.fsZipExtract is not implemented on HarmonyOS yet.');
	}

	async fsGetExternalDirectoryPath(): Promise<string> {
		return this.externalDirectoryPath;
	}

	async fsFileAtPath(path: string): Promise<FileAtPathResult> {
		return {
			uri: `file://${path}`,
			name: path.substring(path.lastIndexOf('/') + 1),
		};
	}

	async resizeImage(_options: Object): Promise<void> {
		throw new Error('JoplinHarmony.resizeImage is not implemented on HarmonyOS yet.');
	}

	async shareFile(path: string, mime: string, filename: string): Promise<void> {
		const uri = fileUri.getUriFromPath(path);
		const parameters: Record<string, Object> = {
			'ability.params.stream': [uri],
			'ohos.extra.param.key.contentTitle': filename,
		};
		const want: Want = {
			action: 'ohos.want.action.sendData',
			type: mime || this.mimeFromFilename(filename),
			uri,
			parameters,
			flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION,
		};
		await this.abilityContext.startAbility(want);
	}

	async shareData(): Promise<EmptyObject> {
		return {};
	}

	shareClose(): void {}

	async pickDocument(options: PickDocumentOptions): Promise<PickDocumentResult[]> {
		const multiple = options.multiple === true;
		const mediaType = options.mediaType ?? '';
		const preferCamera = options.preferCamera === true;

		if (preferCamera || mediaType) {
			return this.pickMediaDocuments(multiple, mediaType);
		}

		const documentSelectOptions = new picker.DocumentSelectOptions();
		documentSelectOptions.maxSelectNumber = multiple ? 500 : 1;
		const documentPicker = new picker.DocumentViewPicker(this.abilityContext);
		const uris = await documentPicker.select(documentSelectOptions);
		return this.copyPickedUrisToCache(uris, 'document');
	}

	async alarmGetInfo(): Promise<null> {
		return null;
	}

	async alarmClear(_id: number): Promise<void> {}

	async alarmSchedule(_notification: Object): Promise<void> {}

	async alarmHasPermissions(): Promise<boolean> {
		return false;
	}

	async alarmRequestPermissions(): Promise<boolean> {
		return false;
	}

	async biometricAuthenticate(_promptMessage: string): Promise<BiometricResult> {
		return {
			success: false,
			error: 'not_available',
		};
	}

	async biometricSensorInfo(): Promise<BiometricSensorInfo> {
		return {
			hasHardware: false,
			supportedSensors: [],
		};
	}

	async takePicture(_options: Object): Promise<PickDocumentResult> {
		const results = await this.pickMediaDocuments(false, 'image');
		if (results.length < 1) throw new Error('No image selected');
		return results[0];
	}

	async audioStartRecording(_options: Object): Promise<void> {
		throw new Error('JoplinHarmony.audioStartRecording is not implemented on HarmonyOS yet.');
	}

	async audioStopRecording(): Promise<FileAtPathResult> {
		throw new Error('JoplinHarmony.audioStopRecording is not implemented on HarmonyOS yet.');
	}

	async audioCancelRecording(): Promise<void> {}

	async speechToText(locale?: string): Promise<string> {
		if (this.speechResolve || this.speechReject) {
			await this.speechToTextCancel();
		}

		await this.ensureMicrophonePermission();
		await this.ensureSpeechEngine(locale ?? 'zh-CN');
		if (!this.speechEngine) throw new Error('Harmony speech recognition engine is not ready.');

		this.speechSessionId = `joplin_stt_${Date.now()}`;
		this.speechResults = [];

		await this.startSpeechAudioCapture();
		const audioInfo: speechRecognizer.AudioInfo = {
			audioType: 'pcm',
			sampleRate: 16000,
			soundChannel: 1,
			sampleBit: 16,
		};

		this.speechEngine.startListening({
			sessionId: this.speechSessionId,
			audioInfo,
		});

		return new Promise<string>((resolve: (text: string) => void, reject: (error: Error) => void) => {
			this.speechResolve = resolve;
			this.speechReject = reject;
		});
	}

	async speechToTextFinish(): Promise<void> {
		await this.finishSpeechRecognition();
	}

	async speechToTextCancel(): Promise<void> {
		await this.cancelSpeechRecognition();
	}

	private ensureBaseDirectories(): void {
		this.ensureDirectory(this.appDirectoryPath);
		this.ensureDirectory(this.cacheDirectoryPath);
	}

	private async ensureMicrophonePermission(): Promise<void> {
		const permission = 'ohos.permission.MICROPHONE';
		const atManager = abilityAccessCtrl.createAtManager();
		const bundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
		const status = await atManager.checkAccessToken(bundleInfo.appInfo.accessTokenId, permission);
		if (status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) return;

		const requestResult = await atManager.requestPermissionsFromUser(this.abilityContext, [permission]);
		const authResults = requestResult.authResults ?? [];
		if (authResults[0] !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
			throw new Error('Microphone permission was not granted.');
		}
	}

	private async ensureSpeechEngine(locale: string): Promise<void> {
		if (this.speechEngine) return;

		await new Promise<void>((resolve: () => void, reject: (error: Error) => void) => {
			const params: speechRecognizer.CreateEngineParams = {
				language: this.normalizeSpeechLocale(locale),
				online: 1,
			};
			speechRecognizer.createEngine(params, (error: BusinessError, engine: speechRecognizer.SpeechRecognitionEngine) => {
				if (error || !engine) {
					reject(new Error(error?.message ?? 'Failed to create Harmony speech recognition engine.'));
					return;
				}

				this.speechEngine = engine;
				this.speechEngine.setListener({
					onStart: (_sessionId: string, _eventMessage: string): void => {},
					onEvent: (_sessionId: string, _eventCode: number, _eventMessage: string): void => {},
					onResult: (_sessionId: string, result: speechRecognizer.SpeechRecognitionResult): void => {
						const recognitionResult = result as SpeechRecognitionResultLike;
						if (recognitionResult?.result) {
							this.speechResults.push(recognitionResult.result);
						}
						if (recognitionResult?.isLast) {
							void this.resolveSpeechRecognition();
						}
					},
					onComplete: (_sessionId: string, _eventMessage: string): void => {
						void this.resolveSpeechRecognition();
					},
					onError: (_sessionId: string, _errorCode: number, errorMessage: string): void => {
						void this.rejectSpeechRecognition(new Error(errorMessage));
					},
				});
				resolve();
			});
		});
	}

	private normalizeSpeechLocale(locale: string): string {
		const normalizedLocale = locale.replace('_', '-').toLowerCase();
		if (normalizedLocale.startsWith('zh')) return 'zh-CN';
		if (normalizedLocale.startsWith('en')) return 'en-US';
		return locale;
	}

	private async startSpeechAudioCapture(): Promise<void> {
		await this.stopSpeechAudioCapture();

		const streamInfo: audio.AudioStreamInfo = {
			samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_16000,
			channels: audio.AudioChannel.CHANNEL_1,
			sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE,
			encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW,
		};
		const capturerInfo: audio.AudioCapturerInfo = {
			source: audio.SourceType.SOURCE_TYPE_MIC,
			capturerFlags: 0,
		};

		this.speechCapturer = await audio.createAudioCapturer({
			streamInfo,
			capturerInfo,
		});
		await this.speechCapturer.start();
		this.speechRunning = true;
		this.readSpeechAudioLoop();
	}

	private readSpeechAudioLoop(): void {
		const readLoop = async () => {
			while (this.speechRunning && this.speechCapturer && this.speechEngine) {
				try {
					const size = await this.speechCapturer.getBufferSize();
					const buffer = await this.speechCapturer.read(size, true);
					if (buffer.byteLength > 0) {
						this.speechEngine.writeAudio(this.speechSessionId, new Uint8Array(buffer));
					}
				} catch (error) {
					console.warn(`JoplinHarmony.speechToText read loop failed: ${JSON.stringify(error)}`);
				}
			}
		};
		void readLoop();
	}

	private async stopSpeechAudioCapture(): Promise<void> {
		this.speechRunning = false;
		if (!this.speechCapturer) return;

		const capturer = this.speechCapturer;
		this.speechCapturer = null;
		try {
			await capturer.stop();
		} catch (error) {
			console.warn(`JoplinHarmony.speechToText stop capture failed: ${JSON.stringify(error)}`);
		}
		try {
			await capturer.release();
		} catch (error) {
			console.warn(`JoplinHarmony.speechToText release capture failed: ${JSON.stringify(error)}`);
		}
	}

	private async finishSpeechRecognition(): Promise<void> {
		await this.stopSpeechAudioCapture();
		try {
			this.speechEngine?.finish(this.speechSessionId);
		} catch (error) {
			await this.rejectSpeechRecognition(error instanceof Error ? error : new Error(JSON.stringify(error)));
		}
	}

	private async cancelSpeechRecognition(): Promise<void> {
		await this.stopSpeechAudioCapture();
		try {
			this.speechEngine?.cancel(this.speechSessionId);
		} catch (error) {
			console.warn(`JoplinHarmony.speechToText cancel failed: ${JSON.stringify(error)}`);
		}
		this.speechResolve = null;
		this.speechReject = null;
		this.speechResults = [];
	}

	private async resolveSpeechRecognition(): Promise<void> {
		await this.stopSpeechAudioCapture();
		const resolve = this.speechResolve;
		this.speechResolve = null;
		this.speechReject = null;

		const text = this.speechResults.join('').trim();
		this.speechResults = [];
		if (resolve) resolve(text);
	}

	private async rejectSpeechRecognition(error: Error): Promise<void> {
		await this.stopSpeechAudioCapture();
		const reject = this.speechReject;
		this.speechResolve = null;
		this.speechReject = null;
		this.speechResults = [];
		if (reject) reject(error);
	}

	private async pickMediaDocuments(multiple: boolean, mediaType: string): Promise<PickDocumentResult[]> {
		const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
		photoSelectOptions.maxSelectNumber = multiple ? 500 : 1;

		switch (mediaType) {
		case 'photo':
		case 'image':
			photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
			break;
		case 'video':
			photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.VIDEO_TYPE;
			break;
		default:
			photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_VIDEO_TYPE;
		}

		const photoPicker = new photoAccessHelper.PhotoViewPicker();
		const result = await photoPicker.select(photoSelectOptions);
		return this.copyPickedUrisToCache(result.photoUris, 'media');
	}

	private copyPickedUrisToCache(uris: string[], prefix: string): PickDocumentResult[] {
		return uris.map((uri: string, index: number): PickDocumentResult => {
			const filename = this.filenameFromUri(uri, `${prefix}-${Date.now()}-${index}`);
			const targetPath = this.uniqueCacheImportPath(filename);
			this.copyUriToPath(uri, targetPath);

			const mime = this.mimeFromFilename(filename);
			return {
				type: mime,
				mime,
				uri: targetPath,
				fileName: filename,
				name: filename,
				sourceUri: uri,
			};
		});
	}

	private copyUriToPath(sourceUri: string, targetPath: string): void {
		this.ensureParentDirectory(targetPath);

		const source = fs.openSync(sourceUri, fs.OpenMode.READ_ONLY);
		const target = fs.openSync(targetPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);

		try {
			const bufferSize = 1024 * 1024;
			let offset = 0;
			let done = false;
			while (!done) {
				const buffer = new ArrayBuffer(bufferSize);
				const bytesRead = fs.readSync(source.fd, buffer, {
					offset,
					length: bufferSize,
				});

				if (bytesRead <= 0) {
					done = true;
				} else {
					fs.writeSync(target.fd, buffer.slice(0, bytesRead));
					offset += bytesRead;
				}
			}
		} finally {
			fs.closeSync(source);
			fs.closeSync(target);
		}
	}

	private uniqueCacheImportPath(filename: string): string {
		const directory = pathJoin(this.cacheDirectoryPath, 'imports');
		this.ensureDirectory(directory);
		const safeFilename = this.sanitiseFilename(filename);
		let output = pathJoin(directory, safeFilename);
		let index = 1;
		while (fs.accessSync(output)) {
			output = pathJoin(directory, `${Date.now()}-${index}-${safeFilename}`);
			index++;
		}
		return output;
	}

	private sanitiseFilename(filename: string): string {
		const trimmed = filename.trim();
		const fallback = trimmed || `joplin-import-${Date.now()}`;
		return fallback.replace(/[\\/:\0]/g, '_');
	}

	private filenameFromUri(uri: string, fallbackBase: string): string {
		const withoutQuery = uri.split('?')[0];
		const encodedName = withoutQuery.substring(withoutQuery.lastIndexOf('/') + 1);
		const decodedName = this.decodeUriComponentSafely(encodedName);
		return this.sanitiseFilename(decodedName || fallbackBase);
	}

	private decodeUriComponentSafely(value: string): string {
		try {
			return decodeURIComponent(value);
		} catch (error) {
			return value;
		}
	}

	private mimeFromFilename(filename: string): string {
		const extension = filename.includes('.') ? filename.substring(filename.lastIndexOf('.') + 1).toLowerCase() : '';
		switch (extension) {
		case 'jpg':
		case 'jpeg':
			return 'image/jpeg';
		case 'png':
			return 'image/png';
		case 'gif':
			return 'image/gif';
		case 'webp':
			return 'image/webp';
		case 'svg':
			return 'image/svg+xml';
		case 'heic':
			return 'image/heic';
		case 'mp4':
			return 'video/mp4';
		case 'mov':
			return 'video/quicktime';
		case 'mp3':
			return 'audio/mpeg';
		case 'm4a':
			return 'audio/mp4';
		case 'wav':
			return 'audio/wav';
		case 'txt':
		case 'md':
			return 'text/plain';
		case 'html':
		case 'htm':
			return 'text/html';
		case 'pdf':
			return 'application/pdf';
		case 'json':
			return 'application/json';
		case 'jex':
			return 'application/jex';
		case 'zip':
			return 'application/zip';
		default:
			return 'application/octet-stream';
		}
	}

	private ensureParentDirectory(path: string): void {
		const index = path.lastIndexOf('/');
		if (index <= 0) return;
		this.ensureDirectory(path.substring(0, index));
	}

	private ensureDirectory(path: string): void {
		if (fs.accessSync(path)) return;
		fs.mkdirSync(path, true);
	}

	private removeDirectory(path: string, recursive: boolean): void {
		if (recursive) {
			const children = fs.listFileSync(path);
			for (const child of children) {
				const childPath = pathJoin(path, child);
				const stat = fs.statSync(childPath);
				if (stat.isDirectory()) {
					this.removeDirectory(childPath, true);
				} else {
					fs.unlinkSync(childPath);
				}
			}
		}
		fs.rmdirSync(path);
	}

	private collectReadDirStats(rootPath: string, relativePath: string, recursive: boolean, output: HarmonyStat[]): void {
		const currentPath = relativePath ? pathJoin(rootPath, relativePath) : rootPath;
		const names = fs.listFileSync(currentPath);
		for (const name of names) {
			const childRelativePath = relativePath ? pathJoin(relativePath, name) : name;
			const childFullPath = pathJoin(rootPath, childRelativePath);
			const stat = fs.statSync(childFullPath);
			output.push(this.statToHarmonyStat(childRelativePath, stat));
			if (recursive && stat.isDirectory()) {
				this.collectReadDirStats(rootPath, childRelativePath, true, output);
			}
		}
	}

	private stringToBytes(value: string): Uint8Array {
		const textEncoder = new util.TextEncoder();
		return textEncoder.encodeInto(value);
	}

	private fileContentToBytes(content: string, encoding: string): Uint8Array {
		if (!content.length) return new Uint8Array(0);
		return encoding === 'base64' ? this.base64ToBytes(content) : this.stringToBytes(content);
	}

	private writeBytesToFile(fd: number, bytes: Uint8Array, offset?: number): void {
		const buffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
		if (buffer.byteLength === 0) return;
		if (offset === undefined) {
			fs.writeSync(fd, buffer);
		} else {
			fs.writeSync(fd, buffer, { offset });
		}
	}

	private bytesToString(bytes: Uint8Array): string {
		const textDecoder = util.TextDecoder.create('utf-8');
		return textDecoder.decodeWithStream(bytes, { stream: false });
	}

	private base64ToBytes(value: string): Uint8Array {
		if (!value.length) return new Uint8Array(0);
		return this.base64Helper.decodeSync(value, util.Type.BASIC);
	}

	private bytesToBase64(bytes: Uint8Array): string {
		if (!bytes.byteLength) return '';
		return this.base64Helper.encodeToStringSync(bytes, util.Type.BASIC);
	}

	private async generateRandomBytes(count: number): Promise<Uint8Array> {
		const random = cryptoFramework.createRandom();
		const output = await random.generateRandom(count);
		return output.data;
	}

	private generateRandomBytesSync(count: number): Uint8Array {
		const random = cryptoFramework.createRandom();
		const output = random.generateRandomSync(count);
		return output.data;
	}

	private async generateRsaKeyPair(keySizeBits: number): Promise<cryptoFramework.KeyPair> {
		const generatorNames = [
			`RSA${keySizeBits}|PRIMES_2`,
			`RSA${keySizeBits}`,
		];
		let lastError: Object | null = null;

		for (const generatorName of generatorNames) {
			try {
				const generator = cryptoFramework.createAsyKeyGenerator(generatorName);
				return await generator.generateKeyPair();
			} catch (error) {
				lastError = error;
			}
		}

		throw new Error(`RSA key generation failed for ${keySizeBits} bits: ${this.errorMessage(lastError)}`);
	}

	private async convertRsaPemKey(publicKey: string | null, privateKey: string | null, keySizeBits: number): Promise<cryptoFramework.KeyPair> {
		const generatorNames = [
			`RSA${keySizeBits}`,
			`RSA${keySizeBits}|PRIMES_2`,
		];
		let lastError: Object | null = null;

		for (const generatorName of generatorNames) {
			try {
				const generator = cryptoFramework.createAsyKeyGenerator(generatorName);
				return await generator.convertPemKey(publicKey, privateKey);
			} catch (error) {
				lastError = error;
			}
		}

		throw new Error(`RSA PEM key conversion failed for ${keySizeBits} bits: ${this.errorMessage(lastError)}`);
	}

	private rsaCipherTransformation(algorithm: string, keySizeBits: number): string {
		if (algorithm === 'rsa-v1') return `RSA${keySizeBits}|PKCS1`;
		return `RSA${keySizeBits}|PKCS1_OAEP|SHA256|MGF1_SHA256`;
	}

	private bytesToNumberArray(bytes: Uint8Array): number[] {
		const output: number[] = [];
		for (let i = 0; i < bytes.length; i++) {
			output.push(bytes[i]);
		}
		return output;
	}

	private async digestBytes(algorithm: string, bytes: Uint8Array): Promise<Uint8Array> {
		const digest = cryptoFramework.createMd(algorithm);
		await digest.update({ data: bytes });
		const output = await digest.digest();
		return output.data;
	}

	private async deriveAesKey(password: string, salt: Uint8Array, options: CryptoOptions): Promise<cryptoFramework.SymKey> {
		const digestAlgorithm = this.harmonyDigestAlgorithm(options.digestAlgorithm);
		const keyLength = Number(options.keyLength);
		if (keyLength !== 16 && keyLength !== 24 && keyLength !== 32) {
			throw new Error(`Unsupported AES key length: ${keyLength}`);
		}

		const kdf = cryptoFramework.createKdf(`PBKDF2|${digestAlgorithm}`);
		const spec: cryptoFramework.PBKDF2Spec = {
			algName: 'PBKDF2',
			password,
			salt,
			iterations: Number(options.iterationCount),
			keySize: keyLength,
		};
		const secret = await kdf.generateSecret(spec);
		const generator = cryptoFramework.createSymKeyGenerator(this.aesKeyAlgorithm(keyLength));
		return generator.convertKey({ data: secret.data });
	}

	private gcmParamsSpec(iv: Uint8Array, associatedData: Uint8Array, authTag: Uint8Array): cryptoFramework.GcmParamsSpec {
		return {
			iv: { data: iv },
			aad: { data: associatedData },
			authTag: { data: authTag },
			algName: 'GcmParamsSpec',
		};
	}

	private cryptoAssociatedData(options: CryptoOptions): Uint8Array {
		if (!options.associatedDataBase64) return new Uint8Array();
		return this.base64ToBytes(options.associatedDataBase64);
	}

	private cryptoAuthTagLength(options: CryptoOptions): number {
		const authTagLength = Number(options.authTagLength);
		if (authTagLength !== 16) {
			throw new Error(`Unsupported AES-GCM auth tag length: ${authTagLength}`);
		}
		return authTagLength;
	}

	private aesKeyAlgorithm(keyLength: number): string {
		if (keyLength === 16) return 'AES128';
		if (keyLength === 24) return 'AES192';
		if (keyLength === 32) return 'AES256';
		throw new Error(`Unsupported AES key length: ${keyLength}`);
	}

	private aesGcmTransformation(cipherAlgorithm: string): string {
		if (cipherAlgorithm === 'aes-128-gcm') return 'AES128|GCM|PKCS7';
		if (cipherAlgorithm === 'aes-192-gcm') return 'AES192|GCM|PKCS7';
		if (cipherAlgorithm === 'aes-256-gcm') return 'AES256|GCM|PKCS7';
		throw new Error(`Unsupported cipher algorithm: ${cipherAlgorithm}`);
	}

	private harmonyDigestAlgorithm(algorithm: string): string {
		switch (algorithm) {
		case 'SHA-1':
			return 'SHA1';
		case 'SHA-256':
			return 'SHA256';
		case 'SHA-384':
			return 'SHA384';
		case 'SHA-512':
			return 'SHA512';
		default:
			throw new Error(`Unsupported digest algorithm: ${algorithm}`);
		}
	}

	private async httpRequest(url: string, options: http.HttpRequestOptions): Promise<HttpResponse> {
		const request = http.createHttp();
		try {
			const response = await request.request(url, options);
			return {
				result: response.result,
				responseCode: Number(response.responseCode),
				header: response.header,
			};
		} finally {
			request.destroy();
		}
	}

	private httpMethod(method: string): http.RequestMethod {
		switch (method.toUpperCase()) {
		case 'OPTIONS':
			return http.RequestMethod.OPTIONS;
		case 'GET':
			return http.RequestMethod.GET;
		case 'HEAD':
			return http.RequestMethod.HEAD;
		case 'POST':
			return http.RequestMethod.POST;
		case 'PUT':
			return http.RequestMethod.PUT;
		case 'DELETE':
			return http.RequestMethod.DELETE;
		case 'TRACE':
			return http.RequestMethod.TRACE;
		case 'CONNECT':
			return http.RequestMethod.CONNECT;
		default:
			throw new Error(`Unsupported HTTP method: ${method}`);
		}
	}

	private responseBodyToBytes(body: string | Object | ArrayBuffer): Uint8Array {
		if (body instanceof ArrayBuffer) return new Uint8Array(body);
		if (typeof body === 'string') return this.stringToBytes(body);
		return this.stringToBytes(JSON.stringify(body));
	}

	private responseBodyToText(body: string | Object | ArrayBuffer): string {
		if (typeof body === 'string') return body;
		if (body instanceof ArrayBuffer) return this.bytesToString(new Uint8Array(body));
		return JSON.stringify(body);
	}

	private readFileBytes(path: string): Uint8Array {
		const stat = fs.statSync(path);
		const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
		try {
			const buffer = new ArrayBuffer(stat.size);
			fs.readSync(file.fd, buffer);
			return new Uint8Array(buffer);
		} finally {
			fs.closeSync(file);
		}
	}

	private requireDatabase(dbId: string): relationalStore.RdbStore {
		const store = this.databases.get(dbId);
		if (!store) throw new Error(`SQLite database handle not found: ${dbId}`);
		return store;
	}

	private sqlParams(params?: Object[]): relationalStore.ValueType[] {
		if (!params) return [];
		return params.map((param: Object): relationalStore.ValueType => {
			if (param === null || param === undefined) return null;
			if (typeof param === 'string' || typeof param === 'number' || typeof param === 'boolean') return param;
			if (param instanceof Uint8Array) return param;
			if (param instanceof ArrayBuffer) return new Uint8Array(param);
			return JSON.stringify(param);
		});
	}

	private sqliteErrorWithContext(operation: string, sql: string, params: relationalStore.ValueType[], error: Object): Error {
		const message = this.errorMessage(error);
		return new Error(`SQLite ${operation} failed: ${message}; SQL: ${sql}; params: ${JSON.stringify(params)}`);
	}

	private errorMessage(error: Object | null | undefined): string {
		if (!error) return 'unknown error';
		if (error instanceof Error) return error.message;
		return JSON.stringify(error);
	}

	private isInsertSql(sql: string): boolean {
		return this.sqlQueryType(sql) === 'INSERT';
	}

	private sqlQueryType(sql: string): string {
		const trimmed = sql.trimStart();
		const firstSpaceIndex = trimmed.search(/\s/);
		const firstWord = firstSpaceIndex < 0 ? trimmed : trimmed.substring(0, firstSpaceIndex);
		return firstWord.toUpperCase();
	}

	private rdbValueToJson(value: relationalStore.ValueType): string | number | boolean | null {
		if (value === null || value === undefined) return null;
		if (typeof value === 'string' || typeof value === 'number' || typeof value === 'boolean') return value;
		if (value instanceof Uint8Array) return this.bytesToBase64(value);
		return String(value);
	}

	private statToHarmonyStat(path: string, stat: fs.Stat): HarmonyStat {
		return {
			path,
			size: stat.size,
			mtime: stat.mtime,
			birthtime: stat.ctime,
			isDirectory: stat.isDirectory(),
		};
	}

	private bytesToHex(bytes: Uint8Array): string {
		let output = '';
		for (let i = 0; i < bytes.length; i++) {
			output += bytes[i].toString(16).padStart(2, '0');
		}
		return output;
	}
}
