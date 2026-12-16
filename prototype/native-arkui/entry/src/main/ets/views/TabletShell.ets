import { uiStore } from '../store/UiStore';
import { NavRail } from '../components/NavRail';
import { NoteListPane } from '../components/NoteListPane';
import { NoteEditorPane } from '../components/NoteEditorPane';
import { DesktopMenuBar } from '../components/DesktopMenuBar';
import { AppColors } from '../core/Theme';

/**
 * Tablet-width shell: a 56 vp dark rail replaces the full sidebar, leaving
 * room for a note list and editor until the window can hold the desktop
 * 3-pane layout.
 */
@ComponentV2
export struct TabletShell {
  build() {
    Column() {
      if (uiStore.showsDesktopMenu) {
        DesktopMenuBar()
      }

      Row() {
        Column() {
          NavRail()
        }
        .width(uiStore.railWidth)
        .height('100%')

        Column() {
          NoteListPane({ showHeaderActions: true, showBorder: true })
        }
        .width(uiStore.noteListWidth)
        .height('100%')

        Column() {
          NoteEditorPane()
        }
        .layoutWeight(1)
        .height('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(AppColors.editorBg)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.editorBg)
  }
}
