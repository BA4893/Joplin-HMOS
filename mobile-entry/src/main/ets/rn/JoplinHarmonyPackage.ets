// Ported from OpenHarmonyPCDeveloper/ohos_joplin (AGPL-3.0-or-later).
// Adapted to the Joplin HarmonyOS project's RNOH 0.82 / API 26 host.

import type common from '@ohos.app.ability.common';
import {
	RNPackageContext,
	RNPackage,
	UITurboModule,
	UITurboModuleContext,
} from '@rnoh/react-native-openharmony/ts';

import JoplinHarmonyModule from './JoplinHarmonyModule';

export default class JoplinHarmonyPackage extends RNPackage {
	private abilityContext: common.UIAbilityContext;

	constructor(ctx: RNPackageContext, abilityContext: common.UIAbilityContext) {
		super(ctx);
		this.abilityContext = abilityContext;
	}

	override getUITurboModuleFactoryByNameMap(): Map<string, (ctx: UITurboModuleContext) => UITurboModule | null> {
		return new Map<string, (ctx: UITurboModuleContext) => UITurboModule | null>()
			.set(JoplinHarmonyModule.NAME, (ctx) => new JoplinHarmonyModule(ctx, this.abilityContext))
			.set(JoplinHarmonyModule.RANDOM_VALUES_NAME, (ctx) => new JoplinHarmonyModule(ctx, this.abilityContext));
	}

	override getDebugName(): string {
		return 'JoplinHarmony';
	}
}
