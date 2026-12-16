import { common } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { AppColors } from '../core/Theme';
import { appStore } from '../store/AppStore';
import { uiStore } from '../store/UiStore';
import { DrawerHost } from '../components/DrawerHost';
import { DialogHost } from '../components/DialogHost';
import { DesktopShell } from '../views/DesktopShell';
import { TabletShell } from '../views/TabletShell';
import { MobileShell } from '../views/MobileShell';

/**
 * Root of the port. The same workspace store drives three shells:
 *   - DesktopShell (2-in-1, >= 1000 vp): sidebar + list + editor
 *   - TabletShell (680–999 vp): rail + list + editor
 *   - MobileShell (< 680 vp): one pane under a dark app bar
 *
 * Overlays (drawer and dialogs) sit above the shell in one Stack, while the
 * system back gesture is routed through the same navigation state.
 */
@Entry
@ComponentV2
struct Index {
  aboutToAppear(): void {
    try {
      uiStore.setDeviceClass(deviceInfo.deviceType);
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      if (context !== undefined) {
        appStore.initialize(context);
      } else {
        appStore.initializeInMemory();
      }
    } catch (error) {
      appStore.initializeInMemory();
    }
  }

  onBackPress(): boolean {
    return uiStore.handleBack();
  }

  @Builder
  loadingView() {
    Column() {
      Text('Joplin')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.white)
      Text('Opening your workspace...')
        .fontSize(13)
        .fontColor('#A9B6C5')
        .margin({ top: 6 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(AppColors.sidebarBg)
  }

  @Builder
  shell() {
    if (uiStore.usesDesktopShell) {
      DesktopShell()
    } else if (uiStore.usesTabletShell) {
      TabletShell()
    } else {
      MobileShell()
    }
  }

  build() {
    Stack() {
      if (appStore.ready && uiStore.measured) {
        this.shell()
        if (uiStore.drawerOpen) {
          DrawerHost()
        }
        DialogHost()
      } else {
        this.loadingView()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.editorBg)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      const width = Number.parseFloat(newValue.width.toString());
      const height = Number.parseFloat(newValue.height.toString());
      uiStore.updateSize(width, height);
    })
  }
}
