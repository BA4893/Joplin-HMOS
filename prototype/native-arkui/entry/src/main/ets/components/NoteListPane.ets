import { appStore } from '../store/AppStore';
import { DialogType, uiStore } from '../store/UiStore';
import { Note } from '../model/Models';
import { AppColors } from '../core/Theme';
import { AppIcon } from './AppIcon';
import { AppIconButton } from './AppIconButton';
import { AppMenuButton } from './AppMenuButton';
import { AppButton } from './AppButton';
import { CheckMark } from './CheckMark';
import { sortMenuItems } from './NoteMenuItems';
import { SearchBox } from './SearchBox';

/**
 * A compact note-list row. The row deliberately reads the note and selection
 * from the observable store by id, so edits and completed-state changes update
 * it without depending on ForEach re-running for the same key.
 */
@ComponentV2
export struct NoteRow {
  @Param noteId: string = '';
  @Local hovered: boolean = false;

  private note(): Note | null {
    return appStore.noteById(this.noteId);
  }

  private title(): string {
    const note = this.note();
    if (note === null) {
      return '';
    }
    return note.title.trim().length > 0 ? note.title : 'Untitled';
  }

  private isTodo(): boolean {
    const note = this.note();
    return note !== null && note.isTodo;
  }

  private completed(): boolean {
    const note = this.note();
    return note !== null && note.isTodo && note.completed;
  }

  private pinned(): boolean {
    const note = this.note();
    return note !== null && note.isPinned;
  }

  private selected(): boolean {
    return appStore.selectedNoteId === this.noteId;
  }

  build() {
    Column() {
      Row() {
        if (this.isTodo()) {
          CheckMark({
            checked: this.completed(),
            visualSize: 15,
            hitPadding: 4,
            onTap: () => {
              appStore.setTodoCompleted(this.noteId, !this.completed());
            }
          })
        }

        Text(this.title())
          .fontSize(15)
          .fontWeight(FontWeight.Normal)
          .fontColor(this.completed() ? AppColors.textMuted : AppColors.textPrimary)
          .decoration({
            type: this.completed() ? TextDecorationType.LineThrough : TextDecorationType.None,
            color: AppColors.textMuted
          })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: this.isTodo() ? 3 : 0 })

        if (this.pinned()) {
          Row() {
            AppIcon({ name: 'push_pin', iconSize: 14, color: '#687583' })
          }
          .margin({ left: 6 })
        }

        if (this.hovered) {
          Row() {
            AppIconButton({
              icon: 'delete',
              buttonSize: 24,
              iconSize: 15,
              color: AppColors.danger,
              hoverBg: '#F8E6E5',
              label: 'Delete note',
              onTap: () => {
                uiStore.openDialog(DialogType.DELETE_NOTE, this.noteId);
              }
            })
          }
          .margin({ left: 4 })
        }
      }
      .width('100%')
      .height(53)
      .padding({ left: 26, right: 12 })
      .alignItems(VerticalAlign.Center)

      Row() {
        Divider()
          .strokeWidth(0.5)
          .color('#D9DADC')
          .layoutWeight(1)
      }
      .width('100%')
      .height(1)
      .padding({ left: 26 })
    }
    .width('100%')
    .height(54)
    .backgroundColor(this.selected() ? AppColors.listSelected :
      (this.hovered ? AppColors.listHover : AppColors.listBg))
    .onClick(() => {
      uiStore.openNoteFromList(this.noteId);
    })
    .onHover((isHover: boolean) => {
      this.hovered = isHover;
    })
  }
}

/**
 * The middle pane on desktop/tablet and the phone's notes screen. Search is
 * shared with the phone app bar via `showHeaderActions`.
 */
@ComponentV2
export struct NoteListPane {
  @Param showHeaderActions: boolean = true;
  @Param showBorder: boolean = true;

  private searchWidth(): number {
    return Math.max(64, (uiStore.noteListWidth - 32) * 0.35);
  }

  private controlSize(): number {
    return Math.max(32, Math.min(43, uiStore.noteListWidth * 0.125));
  }

  private controlIcon(): number {
    return Math.round(this.controlSize() * 0.56);
  }

  private hasVisibleNotes(): boolean {
    return appStore.visibleNotes().length > 0;
  }

  private emptyIcon(): string {
    if (appStore.query.trim().length > 0) {
      return 'search';
    }
    if (appStore.hideCompleted && appStore.notes.length > 0) {
      return 'checklist';
    }
    if (appStore.selectedTag !== '') {
      return 'label';
    }
    return 'note_add';
  }

  private emptyTitle(): string {
    if (appStore.query.trim().length > 0) {
      return 'No notes found';
    }
    if (appStore.hideCompleted && appStore.notes.length > 0) {
      return 'Completed notes are hidden';
    }
    if (appStore.selectedTag !== '') {
      return 'Nothing tagged yet';
    }
    return 'No notes here yet';
  }

  private emptyBody(): string {
    if (appStore.query.trim().length > 0) {
      return 'Nothing matches "' + appStore.query.trim() +
        '". Try a shorter keyword, a tag name, or tag:joplin.';
    }
    if (appStore.hideCompleted && appStore.notes.length > 0) {
      return 'Turn off "Hide completed" in the sort menu to bring finished to-dos back into the list.';
    }
    if (appStore.selectedTag !== '') {
      return 'Add this tag to a note from the note editor and it will appear here.';
    }
    return 'Create a note to capture an idea. Notes are stored on this device and survive a restart.';
  }

  private emptyActionLabel(): string {
    if (appStore.query.trim().length > 0) {
      return 'Clear search';
    }
    if (appStore.hideCompleted && appStore.notes.length > 0) {
      return 'Show completed';
    }
    if (appStore.selectedTag !== '') {
      return 'Show all notes';
    }
    return 'New note';
  }

  private runEmptyAction(): void {
    if (appStore.query.trim().length > 0) {
      appStore.clearQuery();
      return;
    }
    if (appStore.hideCompleted && appStore.notes.length > 0) {
      appStore.setHideCompleted(false);
      return;
    }
    if (appStore.selectedTag !== '') {
      uiStore.pickAllNotes();
      return;
    }
    uiStore.newNote();
  }

  build() {
    Column() {
      Row() {
        if (this.showHeaderActions) {
          Row() {
            SearchBox({ fieldHeight: this.controlSize() })
            }
            .width(this.searchWidth())

          Row({ space: 6 }) {
            Row() {
              AppMenuButton({
                icon: 'calendar_today',
                buttonSize: this.controlSize() - 2,
                iconSize: this.controlIcon(),
                color: AppColors.accent,
                bgColor: AppColors.white,
                hoverBg: '#EDF3FD',
                radius: 0,
                label: 'Sort notes',
                items: sortMenuItems()
              })
              Divider()
                .vertical(true)
                .height(Math.max(17, this.controlSize() - 22))
                .color(AppColors.lineStrong)
              AppIconButton({
                icon: appStore.sortReversed ? 'arrow_downward' : 'arrow_upward',
                buttonSize: this.controlSize() - 2,
                iconSize: this.controlIcon(),
                color: AppColors.accent,
                bgColor: AppColors.white,
                hoverBg: '#EDF3FD',
                radius: 0,
                label: 'Reverse sort order',
                onTap: () => {
                  appStore.toggleSortDirection();
                }
              })
            }
            .height(this.controlSize())
            .border({ width: 1, color: '#C9CDD4' })
            .borderRadius(4)
            .clip(true)

            AppIconButton({
              icon: 'check_box',
              buttonSize: this.controlSize(),
              iconSize: this.controlIcon(),
              color: appStore.hideCompleted ? AppColors.textSecondary : AppColors.white,
              bgColor: appStore.hideCompleted ? AppColors.transparent : AppColors.accent,
              hoverBg: appStore.hideCompleted ? AppColors.hoverNeutral : AppColors.accentPressed,
              radius: 4,
              label: appStore.hideCompleted ? 'Show completed notes' : 'Hide completed notes',
              onTap: () => {
                appStore.setHideCompleted(!appStore.hideCompleted);
              }
            })

            AppIconButton({
              icon: 'note_add',
              buttonSize: this.controlSize(),
              iconSize: this.controlIcon(),
              color: AppColors.white,
              bgColor: AppColors.accent,
              hoverBg: AppColors.accentPressed,
              radius: 4,
              label: 'New note',
              onTap: () => {
                uiStore.newNote();
              }
            })
          }
          .margin({ left: 6 })

          Blank()
        } else {
          Row() {
            SearchBox({ fieldHeight: this.controlSize() })
          }
          .layoutWeight(1)
        }
      }
      .width('100%')
      .padding({
        left: 16,
        right: 12,
        top: 17,
        bottom: 17
      })
      .alignItems(VerticalAlign.Center)

      if (this.hasVisibleNotes()) {
        List() {
          ForEach(appStore.visibleNotes(), (note: Note) => {
            ListItem() {
              NoteRow({ noteId: note.id })
            }
          }, (note: Note) => note.id)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
        .cachedCount(6)
      } else {
        Column() {
          Stack({ alignContent: Alignment.Center }) {
            AppIcon({ name: this.emptyIcon(), iconSize: 30, color: AppColors.textMuted })
          }
          .width(64)
          .height(64)
          .backgroundColor('#E9EDF2')
          .borderRadius(32)

          Text(this.emptyTitle())
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary)
            .margin({ top: 16 })

          Text(this.emptyBody())
            .fontSize(13)
            .fontColor(AppColors.textSecondary)
            .lineHeight(20)
            .textAlign(TextAlign.Center)
            .margin({ top: 8, left: 26, right: 26 })

          Row() {
            AppButton({
              label: this.emptyActionLabel(),
              kind: 'primary',
              onTap: () => {
                this.runEmptyAction();
              }
            })
          }
          .margin({ top: 18 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.listBg)
    .border({
      width: this.showBorder ? { right: 1 } : 0,
      color: AppColors.listBorder
    })
  }
}
