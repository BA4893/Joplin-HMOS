import { appStore } from '../store/AppStore';
import { uiStore } from '../store/UiStore';
import { AppColors } from '../core/Theme';
import { Sidebar } from '../components/Sidebar';
import { NoteListPane } from '../components/NoteListPane';
import { NoteEditorPane } from '../components/NoteEditorPane';
import { DesktopMenuBar } from '../components/DesktopMenuBar';

/**
 * 2-in-1 / desktop shell: persistent notebook rail, note list and editor.
 * Focus mode (reached from the editor toolbar) collapses the two side panes so
 * long notes get the full window.
 */
@ComponentV2
export struct DesktopShell {
  private focusActive(): boolean {
    return uiStore.focusMode && appStore.selectedNote() !== null;
  }

  build() {
    Column() {
      if (uiStore.showsDesktopMenu) {
        DesktopMenuBar()
      }

      if (this.focusActive()) {
        Row() {
          Column() {
            NoteEditorPane()
          }
          .layoutWeight(1)
          .height('100%')
        }
        .width('100%')
        .layoutWeight(1)
        .backgroundColor(AppColors.editorBg)
      } else {
        Row() {
          Column() {
            Sidebar()
          }
          .width(uiStore.sidebarWidth)
          .height('100%')

          Column()
            .width(uiStore.paneGapWidth)
            .height('100%')
            .backgroundColor(AppColors.white)

          Column() {
            NoteListPane({ showHeaderActions: true, showBorder: false })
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.editorBg)
  }
}
