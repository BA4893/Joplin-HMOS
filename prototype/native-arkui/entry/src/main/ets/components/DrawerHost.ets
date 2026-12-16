import { AppColors } from '../core/Theme';
import { uiStore } from '../store/UiStore';
import { AppIconButton } from './AppIconButton';
import { Sidebar } from './Sidebar';

/**
 * Slide-over notebook/tag drawer used on tablet and phone. The desktop shell
 * always shows the sidebar, so it never mounts this overlay.
 */
@ComponentV2
export struct DrawerHost {
  private drawerWidth(): number {
    return Math.min(312, uiStore.width * 0.86);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(AppColors.scrim)
        .onClick(() => {
          uiStore.closeDrawer();
        })

      Row() {
        Sidebar({ drawerMode: true })
      }
      .width(this.drawerWidth())
      .height('100%')
      .onClick(() => {
      })

      Row() {
        AppIconButton({
          icon: 'close',
          buttonSize: 34,
          iconSize: 18,
          color: AppColors.sidebarMuted,
          hoverBg: AppColors.sidebarHover,
          label: 'Close navigation',
          onTap: () => {
            uiStore.closeDrawer();
          }
        })
      }
      .position({ x: this.drawerWidth() - 44, y: 10 })
      .zIndex(2)
    }
    .width('100%')
    .height('100%')
  }
}
