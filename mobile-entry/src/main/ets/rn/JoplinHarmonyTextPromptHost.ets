// Ported from OpenHarmonyPCDeveloper/ohos_joplin (AGPL-3.0-or-later).
// Adapted to the Joplin HarmonyOS project's RNOH 0.82 / API 26 host.

import { JoplinHarmonyTextPromptRequest, JoplinHarmonyTextPromptService } from './JoplinHarmonyTextPromptService';

@Component
export struct JoplinHarmonyTextPromptHost {
	@State request: JoplinHarmonyTextPromptRequest | null = null;
	@State text: string = '';

	aboutToAppear(): void {
		JoplinHarmonyTextPromptService.setListener((request) => {
			this.request = request;
			this.text = request?.initialValue ?? '';
		});
	}

	aboutToDisappear(): void {
		JoplinHarmonyTextPromptService.setListener(null);
	}

	private close(value: string | null): void {
		const request = this.request;
		if (!request) return;

		JoplinHarmonyTextPromptService.resolve(request.id, value);
	}

	build() {
		if (this.request) {
			Stack() {
				Column() {}
					.width('100%')
					.height('100%')
					.backgroundColor($r('app.color.text_prompt_scrim'))
					.onClick(() => {
						this.close(null);
					})
				Column() {
					Text(this.request.title)
						.fontSize(18)
						.fontWeight(FontWeight.Bold)
						.fontColor($r('app.color.text_prompt_text'))
						.width('100%')
						.padding({ bottom: 12 })
					TextArea({ text: this.text, placeholder: this.request.title })
						.width('100%')
						.height(260)
						.borderRadius(8)
						.backgroundColor($r('app.color.text_prompt_input_background'))
						.fontSize(16)
						.fontColor($r('app.color.text_prompt_text'))
						.placeholderColor($r('app.color.text_prompt_placeholder'))
						.padding(10)
						.defaultFocus(true)
						.enableKeyboardOnFocus(true)
						.onChange((value: string) => {
							this.text = value;
						})
					Row() {
						Button('Cancel')
							.buttonStyle(ButtonStyleMode.TEXTUAL)
							.onClick(() => {
								this.close(null);
							})
						Button('OK')
							.buttonStyle(ButtonStyleMode.TEXTUAL)
							.onClick(() => {
								this.close(this.text);
							})
					}
					.justifyContent(FlexAlign.End)
					.width('100%')
					.margin({ top: 12 })
				}
				.width('86%')
				.padding(20)
				.backgroundColor($r('app.color.text_prompt_surface'))
				.borderRadius(20)
			}
			.width('100%')
			.height('100%')
			.alignContent(Alignment.Center)
			.zIndex(10000)
		}
	}
}
