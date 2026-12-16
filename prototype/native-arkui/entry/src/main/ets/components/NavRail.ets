import { appStore } from '../store/AppStore';
import { uiStore } from '../store/UiStore';
import { AppColors } from '../core/Theme';
import { AppIconButton } from './AppIconButton';

/**
 * Slim navigation rail used by the tablet-width 3-pane layout. It opens the
 * full notebook/tag drawer rather than duplicating the desktop sidebar.
 */
@ComponentV2
export struct NavRail {
  private allNotesSelected(): boolean {
    return appStore.query === '' && appStore.selectedTag === '' && appStore.selectedNotebookId === '';
  }

  build() {
    Column({ space: 6 }) {
      AppIconButton({
        icon: 'notes',
        buttonSize: 38,
        iconSize: 20,
        color: AppColors.sidebarIcon,
        bgColor: AppColors.transparent,
        hoverBg: AppColors.sidebarHover,
        active: this.allNotesSelected(),
        activeBg: AppColors.sidebarSelected,
        activeColor: AppColors.white,
        label: 'All notes',
        onTap: () => {
          uiStore.pickAllNotes();
        }
      })

      AppIconButton({
        icon: 'folder_open',
        buttonSize: 38,
        iconSize: 20,
        color: AppColors.sidebarIcon,
        bgColor: AppColors.transparent,
        hoverBg: AppColors.sidebarHover,
        label: 'Notebooks and tags',
        onTap: () => {
          uiStore.openDrawer();
        }
      })

      AppIconButton({
        icon: 'note_add',
        buttonSize: 38,
        iconSize: 20,
        color: AppColors.white,
        bgColor: AppColors.accent,
        hoverBg: AppColors.accentPressed,
        radius: 8,
        label: 'New note',
        onTap: () => {
          uiStore.newNote();
        }
      })

      Blank()

      AppIconButton({
        icon: 'settings',
        buttonSize: 38,
        iconSize: 19,
        color: AppColors.sidebarIcon,
        bgColor: AppColors.transparent,
        hoverBg: AppColors.sidebarHover,
        label: 'Settings',
        onTap: () => {
          uiStore.openSettings();
        }
      })
    }
    .width('100%')
    .height('100%')
    .padding({ top: 16, bottom: 14 })
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(AppColors.sidebarBg)
  }
}
