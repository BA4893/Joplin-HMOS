import { Note } from '../model/Models';
import { appStore } from '../store/AppStore';
import { EditorLayout, MobilePane, uiStore } from '../store/UiStore';
import { AppColors } from '../core/Theme';
import { AppIcon } from './AppIcon';
import { AppIconButton } from './AppIconButton';
import { AppMenuButton } from './AppMenuButton';
import { noteMenuItems, sortMenuItems } from './NoteMenuItems';

/**
 * Dark top app bar of the phone shell. In note mode it mirrors the reference
 * capture's back / notebook switcher / note actions layout; in list mode it
 * carries the library drawer, sort menu and new-note action.
 */
@ComponentV2
export struct MobileAppBar {
  private barBackground(): string {
    return AppColors.sidebarBg;
  }

  private toggleEditing(): void {
    uiStore.toggleEditing();
    if (uiStore.effectiveLayout === EditorLayout.SOURCE) {
      setTimeout(() => {
        try {
          this.getUIContext().getFocusController().requestFocus('joplin-note-body');
        } catch (error) {
          // The editor owns focus once it is attached.
        }
      }, 70);
    }
  }

  private note(): Note | null {
    return appStore.selectedNote();
  }

  private notebookHeader(): string {
    return appStore.selectedNotebookTitle();
  }

  private currentNotebookId(): string {
    const note = this.note();
    return note === null ? '' : note.notebookId;
  }

  private noteActions(): MenuElement[] {
    const note = this.note();
    return note === null ? [] : noteMenuItems(note);
  }

  private notebookSwitcher(): MenuElement[] {
    const items: MenuElement[] = [];
    const current = this.currentNotebookId();
    items.push({
      value: (current === '' ? '✓ ' : '    ') + 'All notes',
      action: () => {
        uiStore.pickAllNotes();
      }
    });
    const top = appStore.topLevelNotebooks();
    for (let i = 0; i < top.length; i++) {
      const notebook = top[i];
      items.push({
        value: (current === notebook.id ? '✓ ' : '    ') + notebook.title,
        action: () => {
          uiStore.pickNotebook(notebook.id);
        }
      });
      const children = appStore.childNotebooks(notebook.id);
      for (let j = 0; j < children.length; j++) {
        const child = children[j];
        items.push({
          value: '      ' + (current === child.id ? '✓ ' : '    ') + child.title,
          action: () => {
            uiStore.pickNotebook(child.id);
          }
        });
      }
    }
    return items;
  }

  @Builder
  noteHeader() {
    Row() {
      AppIconButton({
        icon: 'arrow_back',
        buttonSize: 40,
        iconSize: 22,
        color: AppColors.white,
        hoverBg: '#3A4757',
        label: 'Back to notes',
        onTap: () => {
          uiStore.showNoteList();
        }
      })

      Row() {
        Row() {
          Text(this.notebookHeader())
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.white)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: Math.max(120, uiStore.width - 190) })

          Row() {
            AppIcon({
              name: 'expand_more',
              iconSize: 18,
              color: '#DCE6F1'
            })
          }
          .margin({ left: 4 })
        }
        .height(40)
        .padding({ left: 4, right: 8 })
        .bindMenu(this.notebookSwitcher())
        .accessibilityText('Switch notebook')
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Start)

      Row({ space: 2 }) {
        AppIconButton({
          icon: 'edit',
          buttonSize: 38,
          iconSize: 20,
          color: AppColors.white,
          bgColor: AppColors.transparent,
          hoverBg: '#3A4757',
          active: uiStore.effectiveLayout === EditorLayout.SOURCE,
          activeBg: '#3D5C7D',
          activeColor: AppColors.white,
          label: 'Edit note',
          onTap: () => {
            this.toggleEditing();
          }
        })

        AppMenuButton({
          icon: 'more_horiz',
          buttonSize: 38,
          iconSize: 22,
          color: AppColors.white,
          bgColor: AppColors.transparent,
          hoverBg: '#3A4757',
          label: 'Note actions',
          items: this.noteActions()
        })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 6, right: 6 })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(this.barBackground())
  }

  @Builder
  listHeader() {
    Row() {
      AppIconButton({
        icon: 'menu',
        buttonSize: 40,
        iconSize: 22,
        color: AppColors.white,
        hoverBg: '#3A4757',
        label: 'Open notebooks and tags',
        onTap: () => {
          uiStore.openDrawer();
        }
      })

      Column() {
        Text(appStore.contextTitle())
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.white)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(appStore.noteCountLabel())
          .fontSize(11)
          .fontColor('#A8B6C6')
          .margin({ top: 1 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 4 })

      Row({ space: 4 }) {
        AppMenuButton({
          icon: 'sort',
          buttonSize: 38,
          iconSize: 21,
          color: AppColors.white,
          bgColor: AppColors.transparent,
          hoverBg: '#3A4757',
          label: 'Sort and filter notes',
          items: sortMenuItems()
        })

        AppIconButton({
          icon: 'note_add',
          buttonSize: 38,
          iconSize: 21,
          color: AppColors.white,
          bgColor: AppColors.accent,
          hoverBg: AppColors.accentPressed,
          radius: 7,
          label: 'New note',
          onTap: () => {
            uiStore.newNote();
          }
        })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 6, right: 8 })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(this.barBackground())
  }

  build() {
    if (uiStore.mobilePane === MobilePane.NOTE && this.note() !== null) {
      this.noteHeader()
    } else {
      this.listHeader()
    }
  }
}
