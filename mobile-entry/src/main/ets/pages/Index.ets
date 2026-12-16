import {
  RNOHErrorDialog,
  RNOHCoreContext,
  RNApp,
  ResourceJSBundleProvider,
} from '@rnoh/react-native-openharmony';
import { RNPackage, RNPackageContext } from '@rnoh/react-native-openharmony/ts';
import { createRNPackages } from '../RNPackagesFactory';
import { MobileAppConfig } from '../MobileAppConfig';
import { JoplinHarmonyTextPromptHost } from '../rn/JoplinHarmonyTextPromptHost';

const BUNDLE_RESOURCE: string = MobileAppConfig.useJoplinApp
  ? MobileAppConfig.joplinBundleResource
  : MobileAppConfig.spikeBundleResource;

@Entry
@Component
struct Index {
  @StorageLink('RNOHCoreContext') private rnohCoreContext: RNOHCoreContext | undefined = undefined;

  private buildPackages(ctx: RNPackageContext): RNPackage[] {
    const coreContext = this.rnohCoreContext;
    if (!coreContext) {
      return [];
    }
    return createRNPackages(ctx, coreContext.uiAbilityContext);
  }

  onBackPress(): boolean | undefined {
    if (!this.rnohCoreContext) {
      return false;
    }
    this.rnohCoreContext.dispatchBackPress();
    return true;
  }

  build() {
    Stack() {
      Column() {
        if (this.rnohCoreContext) {
          if (this.rnohCoreContext.isDebugModeEnabled) {
            RNOHErrorDialog({ ctx: this.rnohCoreContext });
          }
          RNApp({
            rnInstanceConfig: {
              createRNPackages: (ctx: RNPackageContext) => this.buildPackages(ctx),
              enableNDKTextMeasuring: true,
              enableBackgroundExecutor: false,
              enableCAPIArchitecture: true,
              fontResourceByFontFamily: {
                'FontAwesome5Free-Regular': $rawfile('fonts/FontAwesome5_Regular.ttf'),
                'FontAwesome5Free-Solid': $rawfile('fonts/FontAwesome5_Solid.ttf'),
                'FontAwesome5Brands-Regular': $rawfile('fonts/FontAwesome5_Brands.ttf'),
                'Ionicons': $rawfile('fonts/Ionicons.ttf'),
                'MaterialDesignIcons': $rawfile('fonts/MaterialDesignIcons.ttf'),
                'MaterialIcons-Regular': $rawfile('fonts/MaterialIcons.ttf'),
                'material': $rawfile('fonts/MaterialIcons.ttf'),
                'material-community': $rawfile('fonts/MaterialCommunityIcons.ttf'),
              },
              arkTsComponentNames: [],
            },
            appKey: MobileAppConfig.appKey,
            jsBundleProvider: new ResourceJSBundleProvider(
              this.rnohCoreContext.uiAbilityContext.resourceManager,
              BUNDLE_RESOURCE,
            ),
          })
        }
      }
      .width('100%')
      .height('100%')
      JoplinHarmonyTextPromptHost()
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.app_background'))
  }
}
