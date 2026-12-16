import { appStore } from '../store/AppStore';
import { DialogType, EditorLayout, uiStore } from '../store/UiStore';
import { AppColors, AppMetrics } from '../core/Theme';
import { noteMenuItems, sortMenuItems } from './NoteMenuItems';

/**
 * One top-level label of the Windows-style menu strip. The first letter is an
 * underlined mnemonic, matching Joplin's Windows title bar menu. Each label
 * owns a native ArkUI popup menu so its entries open below the label.
 */
@ComponentV2
struct DesktopMenuLabel {
  @Param label: string = '';
  @Param items: MenuElement[] = [];
  @Local hovered: boolean = false;

  build() {
    Button() {
      Text() {
        Span(this.label.substring(0, 1))
          .decoration({
            type: TextDecorationType.Underline,
            color: AppColors.menuText
          })
        Span(this.label.substring(1))
      }
      .fontSize(14)
      .fontWeight(FontWeight.Normal)
      .fontColor(AppColors.menuText)
    }
    .type(ButtonType.Normal)
    .stateEffect(false)
    .height(AppMetrics.menuBarHeight)
    .padding({ left: 9, right: 9, top: 0, bottom: 0 })
    .backgroundColor(this.hovered ? AppColors.menuHover : AppColors.menuBg)
    .borderRadius(0)
    .bindMenu(this.items)
    .onHover((isHover: boolean) => {
      this.hovered = isHover;
    })
    .accessibilityText(this.label + ' menu')
  }
}

/**
 * Joplin's Windows desktop menu strip: File, Edit, View, Go, Notebook, Note,
 * Tools and Help. Every entry is functional except capabilities the port does
 * not implement (sync, import/export) which are deliberately not listed.
 */
@ComponentV2
export struct DesktopMenuBar {
  private checked(selected: boolean, label: string): string {
    return (selected ? '✓ ' : '    ') + label;
  }

  private focusField(id: string): void {
    setTimeout(() => {
      try {
        this.getUIContext().getFocusController().requestFocus(id);
      } catch (error) {
        // The field may be between layouts; focusing is best-effort.
      }
    }, 80);
  }

  private findInNotes(): void {
    if (uiStore.focusMode) {
      uiStore.focusMode = false;
    }
    this.focusField('joplin-search');
  }

  private notebookIsCurrent(notebookId: string): boolean {
    return appStore.query === '' && appStore.selectedTag === '' &&
      appStore.selectedNotebookId === notebookId;
  }

  private allNotesAreCurrent(): boolean {
    return appStore.query === '' && appStore.selectedTag === '' &&
      appStore.selectedNotebookId === '';
  }

  private fileItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: 'New note',
      action: () => {
        uiStore.newNote();
      }
    });
    items.push({
      value: 'New to-do',
      action: () => {
        uiStore.newNote(true);
      }
    });
    items.push({
      value: 'New notebook...',
      action: () => {
        uiStore.openDialog(DialogType.NEW_NOTEBOOK);
      }
    });
    return items;
  }

  private editItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: 'Find in notes...',
      action: () => {
        this.findInNotes();
      }
    });
    if (appStore.selectedNote() !== null) {
      items.push({
        value: 'Rename note',
        action: () => {
          this.focusField('joplin-note-title');
        }
      });
      items.push({
        value: 'Edit tags...',
        action: () => {
          uiStore.openTagsForSelected();
        }
      });
    }
    return items;
  }

  private viewItems(): MenuElement[] {
    const items: MenuElement[] = [];
    const layout = uiStore.effectiveLayout;
    if (uiStore.canShowSplit) {
      items.push({
        value: this.checked(layout === EditorLayout.SPLIT, 'Split editor'),
        action: () => {
          uiStore.setEditorLayout(EditorLayout.SPLIT);
        }
      });
    }
    items.push({
      value: this.checked(layout === EditorLayout.SOURCE, 'Markdown source'),
      action: () => {
        uiStore.setEditorLayout(EditorLayout.SOURCE);
      }
    });
    items.push({
      value: this.checked(layout === EditorLayout.PREVIEW, 'Markdown preview'),
      action: () => {
        uiStore.setEditorLayout(EditorLayout.PREVIEW);
      }
    });
    if (uiStore.usesDesktopShell) {
      items.push({
        value: this.checked(uiStore.focusMode, 'Focus mode'),
        action: () => {
          uiStore.toggleFocusMode();
        }
      });
    }
    const sortItems = sortMenuItems();
    for (let i = 0; i < sortItems.length; i++) {
      items.push(sortItems[i]);
    }
    return items;
  }

  private goItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: this.checked(this.allNotesAreCurrent(), 'All notes'),
      action: () => {
        uiStore.pickAllNotes();
      }
    });
    const notebooks = appStore.topLevelNotebooks();
    for (let i = 0; i < notebooks.length; i++) {
      const notebookId = notebooks[i].id;
      const notebookTitle = notebooks[i].title;
      items.push({
        value: this.checked(this.notebookIsCurrent(notebookId), notebookTitle),
        action: () => {
          uiStore.pickNotebook(notebookId);
        }
      });
    }
    return items;
  }

  private notebookItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: 'New notebook...',
      action: () => {
        uiStore.openDialog(DialogType.NEW_NOTEBOOK);
      }
    });
    const notebooks = appStore.topLevelNotebooks();
    for (let i = 0; i < notebooks.length; i++) {
      const notebookId = notebooks[i].id;
      const notebookTitle = notebooks[i].title;
      items.push({
        value: notebookTitle,
        action: () => {
          uiStore.pickNotebook(notebookId);
        }
      });
    }
    return items;
  }

  private noteItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: 'New note',
      action: () => {
        uiStore.newNote();
      }
    });
    items.push({
      value: 'New to-do',
      action: () => {
        uiStore.newNote(true);
      }
    });
    const note = appStore.selectedNote();
    if (note !== null) {
      const noteActions = noteMenuItems(note);
      for (let i = 0; i < noteActions.length; i++) {
        items.push(noteActions[i]);
      }
    }
    return items;
  }

  private toolItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: 'Options...',
      action: () => {
        uiStore.openSettings();
      }
    });
    items.push({
      value: 'Synchronise',
      action: () => {
        uiStore.openSettings();
      }
    });
    items.push({
      value: 'Restore sample notes...',
      action: () => {
        uiStore.openDialog(DialogType.RESET_CONFIRM);
      }
    });
    return items;
  }

  private helpItems(): MenuElement[] {
    const items: MenuElement[] = [];
    items.push({
      value: 'About this port...',
      action: () => {
        uiStore.openSettings();
      }
    });
    items.push({
      value: 'Joplin website',
      action: () => {
        uiStore.openLink('https://www.joplinapp.org');
      }
    });
    items.push({
      value: 'Joplin forum',
      action: () => {
        uiStore.openLink('https://discourse.joplinapp.org');
      }
    });
    return items;
  }

  build() {
    Row() {
      DesktopMenuLabel({ label: 'File', items: this.fileItems() })
      DesktopMenuLabel({ label: 'Edit', items: this.editItems() })
      DesktopMenuLabel({ label: 'View', items: this.viewItems() })
      DesktopMenuLabel({ label: 'Go', items: this.goItems() })
      DesktopMenuLabel({ label: 'Notebook', items: this.notebookItems() })
      DesktopMenuLabel({ label: 'Note', items: this.noteItems() })
      DesktopMenuLabel({ label: 'Tools', items: this.toolItems() })
      DesktopMenuLabel({ label: 'Help', items: this.helpItems() })
    }
    .width('100%')
    .height(AppMetrics.menuBarHeight)
    .padding({ left: 4, right: 4 })
    .backgroundColor(AppColors.menuBg)
    .alignItems(VerticalAlign.Center)
  }
}
