import { appStore } from '../store/AppStore';
import { MobilePane, uiStore } from '../store/UiStore';
import { AppColors } from '../core/Theme';
import { MobileAppBar } from '../components/MobileAppBar';
import { NoteListPane } from '../components/NoteListPane';
import { NoteEditorPane } from '../components/NoteEditorPane';

/**
 * Phone shell: one pane at a time under a dark app bar. A fresh launch opens
 * the selected note (as in the reference capture); the back arrow and the
 * system back gesture lead to the notes list and the notebook drawer.
 */
@ComponentV2
export struct MobileShell {
  private showingNote(): boolean {
    return uiStore.mobilePane === MobilePane.NOTE && appStore.selectedNote() !== null;
  }

  build() {
    Column() {
      MobileAppBar()

      Column() {
        if (this.showingNote()) {
          NoteEditorPane()
        } else {
          NoteListPane({ showHeaderActions: false, showBorder: false })
        }
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor(AppColors.listBg)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.white)
  }
}
