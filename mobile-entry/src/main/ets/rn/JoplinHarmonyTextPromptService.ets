// Ported from OpenHarmonyPCDeveloper/ohos_joplin (AGPL-3.0-or-later).
// Adapted to the Joplin HarmonyOS project's RNOH 0.82 / API 26 host.

export interface JoplinHarmonyTextPromptRequest {
	id: number;
	title: string;
	initialValue: string;
	resolve: (value: string | null) => void;
}

type TextPromptListener = (request: JoplinHarmonyTextPromptRequest | null) => void;

export class JoplinHarmonyTextPromptService {
	private static listener: TextPromptListener | null = null;
	private static activeRequest: JoplinHarmonyTextPromptRequest | null = null;
	private static requestId: number = 0;

	static setListener(listener: TextPromptListener | null): void {
		JoplinHarmonyTextPromptService.listener = listener;
		if (listener) {
			listener(JoplinHarmonyTextPromptService.activeRequest);
		}
	}

	static prompt(title: string, initialValue: string): Promise<string | null> {
		return new Promise<string | null>((resolve) => {
			JoplinHarmonyTextPromptService.requestId += 1;
			JoplinHarmonyTextPromptService.activeRequest = {
				id: JoplinHarmonyTextPromptService.requestId,
				title,
				initialValue,
				resolve,
			};
			if (JoplinHarmonyTextPromptService.listener) {
				JoplinHarmonyTextPromptService.listener(JoplinHarmonyTextPromptService.activeRequest);
			}
		});
	}

	static resolve(id: number, value: string | null): void {
		const request = JoplinHarmonyTextPromptService.activeRequest;
		if (!request || request.id !== id) return;

		JoplinHarmonyTextPromptService.activeRequest = null;
		request.resolve(value);
		if (JoplinHarmonyTextPromptService.listener) {
			JoplinHarmonyTextPromptService.listener(null);
		}
	}
}
