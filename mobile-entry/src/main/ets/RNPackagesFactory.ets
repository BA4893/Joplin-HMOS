import type common from '@ohos.app.ability.common';
import { RNPackage, RNPackageContext } from '@rnoh/react-native-openharmony/ts';
import { ClipboardPackage } from '@react-native-ohos/clipboard';
import { NetInfoPackage } from '@react-native-ohos/netinfo';
import { RNDeviceInfoPackage } from '@react-native-ohos/react-native-device-info';
import { DocumentPickerPackage } from '@react-native-ohos/react-native-document-picker/ts';
import { RNFileViewerPackage } from '@react-native-ohos/react-native-file-viewer/ts';
import { ImagePickerViewPackage } from '@react-native-ohos/react-native-image-picker';
import { RNInAppBrowserPackage } from '@react-native-ohos/react-native-inappbrowser-reborn/ts';
import { RNLocalizePackage } from '@react-native-ohos/react-native-localize';
import { PermissionsPackage } from '@react-native-ohos/react-native-permissions/ts';
import { SafeAreaViewPackage } from '@react-native-ohos/react-native-safe-area-context';
import { RNSharePackage } from '@react-native-ohos/react-native-share';
import { SQLitePluginPackage } from '@react-native-ohos/react-native-sqlite-storage/ts';
import { SvgPackage } from '@react-native-ohos/react-native-svg';
import { WebViewPackage } from '@react-native-ohos/react-native-webview/ts';
import { ZipArchivePackage } from '@react-native-ohos/react-native-zip-archive';
import JoplinHarmonyPackage from './rn/JoplinHarmonyPackage';

export function createRNPackages(ctx: RNPackageContext, abilityContext: common.UIAbilityContext): RNPackage[] {
  return [
    new ClipboardPackage(ctx),
    new NetInfoPackage(ctx),
    new RNDeviceInfoPackage(ctx),
    new DocumentPickerPackage(ctx),
    new RNFileViewerPackage(ctx),
    new ImagePickerViewPackage(ctx),
    new RNInAppBrowserPackage(ctx),
    new RNLocalizePackage(ctx),
    new PermissionsPackage(ctx),
    new SafeAreaViewPackage(ctx),
    new RNSharePackage(ctx),
    new SQLitePluginPackage(ctx),
    new SvgPackage(ctx),
    new WebViewPackage(ctx),
    new ZipArchivePackage(ctx),
    new JoplinHarmonyPackage(ctx, abilityContext),
  ];
}
