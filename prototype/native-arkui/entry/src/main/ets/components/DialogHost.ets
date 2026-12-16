import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppColors } from '../core/Theme';
import { formatLongDate, formatNoteDate } from '../core/TimeFormat';
import { Note, Notebook } from '../model/Models';
import { appStore } from '../store/AppStore';
import { DialogType, EditorLayout, MobilePane, uiStore } from '../store/UiStore';
import { AppButton } from './AppButton';
import { AppIcon } from './AppIcon';
import { AppIconButton } from './AppIconButton';

function dialogWidth(maxWidth: number): number {
  return Math.min(maxWidth, Math.max(280, uiStore.width - 32));
}

function countWords(text: string): number {
  let count = 0;
  let inside = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text.charAt(i);
    const space = ch === ' ' || ch === '\n' || ch === '\t' || ch === '\r';
    if (space) {
      inside = false;
    } else if (!inside) {
      count++;
      inside = true;
    }
  }
  return count;
}

function isWebLink(url: string): boolean {
  return url.startsWith('http://') || url.startsWith('https://');
}

function displayTarget(url: string): string {
  if (url.startsWith('attachment:')) {
    return url.substring('attachment:'.length);
  }
  return url;
}

@ComponentV2
struct NewNotebookDialog {
  @Local name: string = '';

  private createNotebook(): void {
    appStore.createNotebook(this.name);
    uiStore.closeDrawer();
    uiStore.closeDialog();
    if (uiStore.usesMobileShell) {
      uiStore.mobilePane = MobilePane.LIST;
    }
  }

  build() {
    Column() {
      Row() {
        Text('New notebook')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('Give the notebook a name. It will be added to the top level of your library.')
        .fontSize(13)
        .lineHeight(19)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 8, bottom: 14 })
        .width('100%')

      TextInput({ text: this.name, placeholder: 'Notebook title' })
        .fontSize(14)
        .fontColor(AppColors.textPrimary)
        .placeholderColor(AppColors.placeholder)
        .height(40)
        .backgroundColor(AppColors.white)
        .border({ width: 1, color: '#C7D0D9' })
        .borderRadius(6)
        .padding({ left: 10, right: 10 })
        .caretColor(AppColors.accent)
        .onChange((value: string) => {
          this.name = value;
        })
        .onSubmit(() => {
          this.createNotebook();
        })

      Row({ space: 8 }) {
        AppButton({
          label: 'Cancel',
          kind: 'outline',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
        AppButton({
          label: 'Create',
          kind: 'primary',
          onTap: () => {
            this.createNotebook();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 18 })
    }
    .width(dialogWidth(400))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct TagEditorDialog {
  @Local tagInput: string = '';
  @Local hint: string = '';

  private note(): Note | null {
    return appStore.noteById(uiStore.dialogNoteId);
  }

  private tags(): string[] {
    const note = this.note();
    return note === null ? [] : note.tags;
  }

  private suggestions(): string[] {
    const result: string[] = [];
    const tags = this.tags();
    const all = appStore.allTags();
    for (let i = 0; i < all.length; i++) {
      let present = false;
      for (let j = 0; j < tags.length; j++) {
        if (tags[j].toLowerCase() === all[i].name.toLowerCase()) {
          present = true;
          break;
        }
      }
      if (!present) {
        result.push(all[i].name);
      }
    }
    return result;
  }

  private addCurrent(): void {
    if (this.tagInput.trim().length === 0) {
      return;
    }
    const added = appStore.addTag(uiStore.dialogNoteId, this.tagInput);
    if (added) {
      this.tagInput = '';
      this.hint = '';
    } else {
      this.hint = 'That tag is already on this note.';
    }
  }

  build() {
    Column() {
      Row() {
        Text('Tags')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('Tap a tag to remove it, or add a new tag below.')
        .fontSize(13)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 6, bottom: 12 })
        .width('100%')

      if (this.tags().length === 0) {
        Text('No tags on this note yet.')
          .fontSize(13)
          .fontColor(AppColors.textMuted)
          .width('100%')
          .margin({ bottom: 10 })
      } else {
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(this.tags(), (tag: string) => {
            Row() {
              Text(tag)
                .fontSize(12.5)
                .fontColor(AppColors.chipText)
              Row() {
                AppIcon({ name: 'close', iconSize: 12, color: AppColors.textMuted })
              }
              .margin({ left: 5 })
            }
            .height(28)
            .padding({ left: 10, right: 8 })
            .backgroundColor(AppColors.chipBg)
            .borderRadius(14)
            .margin({ right: 6, bottom: 6 })
            .onClick(() => {
              appStore.removeTag(uiStore.dialogNoteId, tag);
            })
          }, (tag: string) => tag)
        }
        .width('100%')
        .margin({ bottom: 6 })
      }

      Row({ space: 8 }) {
        Row() {
          TextInput({ text: this.tagInput, placeholder: 'Add a tag...' })
            .fontSize(14)
            .fontColor(AppColors.textPrimary)
            .placeholderColor(AppColors.placeholder)
            .height(38)
            .layoutWeight(1)
            .backgroundColor(AppColors.white)
            .border({ width: 1, color: '#C7D0D9' })
            .borderRadius(6)
            .padding({ left: 10, right: 10 })
            .caretColor(AppColors.accent)
            .onChange((value: string) => {
              this.tagInput = value;
              this.hint = '';
            })
            .onSubmit(() => {
              this.addCurrent();
            })
        }
        .layoutWeight(1)

        AppIconButton({
          icon: 'add',
          buttonSize: 38,
          iconSize: 20,
          color: AppColors.white,
          bgColor: AppColors.accent,
          hoverBg: AppColors.accentPressed,
          radius: 6,
          label: 'Add tag',
          onTap: () => {
            this.addCurrent();
          }
        })
      }
      .width('100%')

      if (this.hint.length > 0) {
        Text(this.hint)
          .fontSize(12)
          .fontColor(AppColors.danger)
          .margin({ top: 6 })
          .width('100%')
      }

      if (this.suggestions().length > 0) {
        Text('Existing tags')
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textMuted)
          .margin({ top: 16, bottom: 8 })
          .width('100%')

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(this.suggestions(), (tag: string) => {
            Row() {
              Text(tag)
                .fontSize(12.5)
                .fontColor(AppColors.textSecondary)
            }
            .height(28)
            .padding({ left: 10, right: 10 })
            .border({ width: 1, color: AppColors.lineStrong })
            .borderRadius(14)
            .margin({ right: 6, bottom: 6 })
            .onClick(() => {
              appStore.addTag(uiStore.dialogNoteId, tag);
            })
          }, (tag: string) => tag)
        }
        .width('100%')
      }

      Row() {
        AppButton({
          label: 'Done',
          kind: 'primary',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 16 })
    }
    .width(dialogWidth(460))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct NoteInfoDialog {
  private note(): Note | null {
    return appStore.noteById(uiStore.dialogNoteId);
  }

  private noteTitle(): string {
    const note = this.note();
    if (note === null) {
      return 'Note not found';
    }
    return note.title.trim().length > 0 ? note.title : 'Untitled';
  }

  private noteBody(): string {
    const note = this.note();
    return note === null ? '' : note.body;
  }

  private noteNotebook(): string {
    const note = this.note();
    return note === null ? 'No notebook' : appStore.notebookPath(note.notebookId);
  }

  private noteKind(): string {
    const note = this.note();
    if (note === null) {
      return '';
    }
    if (note.isTodo) {
      return note.completed ? 'To-do · completed' : 'To-do · open';
    }
    return 'Note';
  }

  private createdLabel(): string {
    const note = this.note();
    return note === null ? '' : formatLongDate(note.createdAt);
  }

  private updatedLabel(): string {
    const note = this.note();
    return note === null ? '' : formatLongDate(note.updatedAt);
  }

  private tagSummary(): string {
    const note = this.note();
    if (note === null || note.tags.length === 0) {
      return 'No tags';
    }
    return note.tags.join(', ');
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(12.5)
        .fontColor(AppColors.textMuted)
        .width(92)
      Text(value)
        .fontSize(13)
        .fontColor(AppColors.textPrimary)
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .margin({ top: 5, bottom: 5 })
  }

  build() {
    Column() {
      Row() {
        Text('Note info')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.noteTitle())
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .margin({ top: 12, bottom: 10 })
        .width('100%')

      this.infoRow('Notebook', this.noteNotebook())
      this.infoRow('Type', this.noteKind())
      this.infoRow('Created', this.createdLabel())
      this.infoRow('Updated', this.updatedLabel())
      this.infoRow('Words', countWords(this.noteBody()).toString())
      this.infoRow('Tags', this.tagSummary())

      Row() {
        AppButton({
          label: 'Close',
          kind: 'primary',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 16 })
    }
    .width(dialogWidth(430))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct MoveNoteDialog {
  private currentNotebookId(): string {
    const note = appStore.noteById(uiStore.dialogNoteId);
    return note === null ? '' : note.notebookId;
  }

  private moveTo(notebookId: string): void {
    if (appStore.moveNote(uiStore.dialogNoteId, notebookId)) {
      uiStore.closeDialog();
      if (uiStore.usesMobileShell) {
        uiStore.mobilePane = MobilePane.LIST;
      }
    }
  }

  private listHeight(): number {
    return Math.min(330, Math.max(96, appStore.notebooks.length * 44 + 10));
  }

  @Builder
  notebookRow(notebook: Notebook, depth: number) {
    Row() {
      if (depth > 0) {
        Row().width(depth * 18)
      }
      AppIcon({ name: 'description', iconSize: 16, color: AppColors.textSecondary })
      Text(notebook.title)
        .fontSize(14)
        .fontColor(AppColors.textPrimary)
        .layoutWeight(1)
        .margin({ left: 9 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.currentNotebookId() === notebook.id) {
        AppIcon({ name: 'check', iconSize: 17, color: AppColors.accent })
      }
    }
    .width('100%')
    .height(44)
    .padding({ left: 10, right: 10 })
    .backgroundColor(this.currentNotebookId() === notebook.id ? AppColors.accentSoft : AppColors.transparent)
    .borderRadius(7)
    .onClick(() => {
      this.moveTo(notebook.id);
    })
  }

  build() {
    Column() {
      Row() {
        Text('Move to notebook')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('Choose a destination. Tapping a notebook moves the note immediately.')
        .fontSize(13)
        .lineHeight(19)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 6, bottom: 10 })
        .width('100%')

      Scroll() {
        Column() {
          ForEach(appStore.topLevelNotebooks(), (notebook: Notebook) => {
            Column() {
              this.notebookRow(notebook, 0)
              ForEach(appStore.childNotebooks(notebook.id), (child: Notebook) => {
                this.notebookRow(child, 1)
              }, (child: Notebook) => child.id)
            }
            .width('100%')
          }, (notebook: Notebook) => notebook.id)
        }
        .width('100%')
      }
      .width('100%')
      .height(this.listHeight())
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring)

      Row() {
        AppButton({
          label: 'Cancel',
          kind: 'outline',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 14 })
    }
    .width(dialogWidth(420))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct DeleteNoteDialog {
  private noteTitle(): string {
    const note = appStore.noteById(uiStore.dialogNoteId);
    if (note === null) {
      return 'this note';
    }
    return note.title.trim().length > 0 ? note.title : 'Untitled';
  }

  private confirmDelete(): void {
    appStore.deleteNote(uiStore.dialogNoteId);
    uiStore.closeDialog();
    if (uiStore.usesMobileShell) {
      uiStore.mobilePane = MobilePane.LIST;
    }
    if (appStore.selectedNote() === null) {
      uiStore.focusMode = false;
    }
  }

  build() {
    Column() {
      Row() {
        Text('Delete note?')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('"' + this.noteTitle() + '" will be removed from this device. This cannot be undone.')
        .fontSize(14)
        .lineHeight(21)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 12, bottom: 6 })
        .width('100%')

      Row({ space: 8 }) {
        AppButton({
          label: 'Cancel',
          kind: 'outline',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
        AppButton({
          label: 'Delete',
          kind: 'danger',
          onTap: () => {
            this.confirmDelete();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 18 })
    }
    .width(dialogWidth(410))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct SettingsDialog {
  private scrollHeight(): number {
    return Math.min(440, Math.max(210, uiStore.height - 280));
  }

  private saveStatus(): string {
    if (appStore.storageError.length > 0) {
      return 'Not saved';
    }
    return appStore.saving ? 'Saving...' : 'Saved on device';
  }

  private lastSaved(): string {
    return appStore.lastSavedAt > 0 ? formatNoteDate(appStore.lastSavedAt) : 'Not yet';
  }

  private openResetConfirmation(): void {
    uiStore.openDialog(DialogType.RESET_CONFIRM);
  }

  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontSize(11.5)
      .fontWeight(FontWeight.Bold)
      .letterSpacing(1.1)
      .fontColor(AppColors.textMuted)
      .margin({ top: 16, bottom: 8 })
      .width('100%')
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor(AppColors.textSecondary)
        .layoutWeight(1)
      Text(value)
        .fontSize(13)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 5, bottom: 5 })
  }

  build() {
    Column() {
      Row() {
        Text('Settings')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column() {
          this.sectionTitle('WORKSPACE')
          this.infoRow('Notes', appStore.notes.length.toString())
          this.infoRow('Notebooks', appStore.notebooks.length.toString())
          this.infoRow('Tags', appStore.allTags().length.toString())
          this.infoRow('Storage', appStore.storageMode)
          this.infoRow('Save status', this.saveStatus())
          this.infoRow('Last saved', this.lastSaved())

          if (appStore.storageError.length > 0) {
            Text(appStore.storageError)
              .fontSize(12.5)
              .lineHeight(18)
              .fontColor(AppColors.danger)
              .margin({ top: 6 })
              .width('100%')
          }

          this.sectionTitle('SYNCHRONISATION')
          Row() {
            AppIcon({ name: 'cloud_off', iconSize: 20, color: AppColors.textMuted })
            Column() {
              Text('Not configured')
                .fontSize(13.5)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColors.textPrimary)
              Text('This build is local-first. S3, WebDAV, Joplin Server and end-to-end encryption are not included yet, and notes never leave this device.')
                .fontSize(12.5)
                .lineHeight(18)
                .fontColor(AppColors.textSecondary)
                .margin({ top: 3 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .margin({ left: 10 })
          }
          .width('100%')
          .padding(12)
          .backgroundColor('#F5F7FA')
          .borderRadius(8)
          .alignItems(VerticalAlign.Top)

          this.sectionTitle('SAMPLE CONTENT')
          Text('The workspace starts with the Joplin desktop sample library so the port can be explored offline. Restoring the samples replaces everything currently stored in the app.')
            .fontSize(12.5)
            .lineHeight(19)
            .fontColor(AppColors.textSecondary)
            .width('100%')
          Row() {
            AppButton({
              label: 'Restore sample notes',
              kind: 'outline',
              onTap: () => {
                this.openResetConfirmation();
              }
            })
          }
          .width('100%')
          .margin({ top: 10 })

          this.sectionTitle('ABOUT')
          Text('Joplin for HarmonyOS · 1.0.0')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
            .width('100%')
          Text('A native port prototype of the Joplin workspace for 2-in-1, tablet and phone. Joplin is an open-source, local-first note-taking project: joplinapp.org. This build keeps notes in ArkData Preferences and renders Markdown with ArkUI.')
            .fontSize(12.5)
            .lineHeight(19)
            .fontColor(AppColors.textSecondary)
            .margin({ top: 4 })
            .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ right: 6, bottom: 8 })
      }
      .width('100%')
      .height(this.scrollHeight())
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring)
      .margin({ top: 4 })

      Row() {
        AppButton({
          label: 'Close',
          kind: 'primary',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 12 })
    }
    .width(dialogWidth(540))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct LinkDialog {
  @Local status: string = '';

  private target(): string {
    return displayTarget(uiStore.dialogData);
  }

  private web(): boolean {
    return isWebLink(uiStore.dialogData);
  }

  private openBrowser(): void {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      context.openLink(uiStore.dialogData).then(() => {
        uiStore.closeDialog();
      }).catch((error: BusinessError) => {
        this.status = 'The link could not be opened on this device.';
      });
    } catch (error) {
      this.status = 'The link could not be opened on this device.';
    }
  }

  build() {
    Column() {
      Row() {
        Text(this.web() ? 'Link' : 'Linked attachment')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row() {
        AppIcon({
          name: this.web() ? 'link' : 'attach_file',
          iconSize: 20,
          color: AppColors.textMuted
        })
        Text(this.target())
          .fontSize(14)
          .fontColor(this.web() ? AppColors.link : AppColors.textPrimary)
          .layoutWeight(1)
          .margin({ left: 10 })
          .wordBreak(WordBreak.BREAK_WORD)
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F5F7FA')
      .borderRadius(8)
      .margin({ top: 14 })
      .alignItems(VerticalAlign.Top)

      Text(this.web() ?
        'This link opens in the system browser.' :
        'The linked file is not bundled with this prototype. The Markdown link is preserved in the note so it can be opened once Joplin resources or sync are connected.')
        .fontSize(13)
        .lineHeight(20)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 12 })
        .width('100%')

      if (this.status.length > 0) {
        Text(this.status)
          .fontSize(12)
          .fontColor(AppColors.danger)
          .margin({ top: 8 })
          .width('100%')
      }

      Row({ space: 8 }) {
        AppButton({
          label: 'Close',
          kind: 'outline',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
        if (this.web()) {
          AppButton({
            label: 'Open in browser',
            kind: 'primary',
            onTap: () => {
              this.openBrowser();
            }
          })
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 16 })
    }
    .width(dialogWidth(430))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct ImageInsertDialog {
  private insertImage(fileName: string, alt: string): void {
    const note = appStore.noteById(uiStore.dialogNoteId);
    if (note === null) {
      uiStore.closeDialog();
      return;
    }
    let body = note.body;
    if (body.length > 0 && !body.endsWith('\n')) {
      body += '\n';
    }
    if (body.length > 0 && !body.endsWith('\n\n')) {
      body += '\n';
    }
    body += '![' + alt + '](' + fileName + ')';
    appStore.updateNoteBody(note.id, body);
    uiStore.closeDialog();
  }

  build() {
    Column() {
      Row() {
        Text('Insert image')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('Choose one of the sample posters. It is inserted as a Markdown image at the end of the note.')
        .fontSize(13)
        .lineHeight(19)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 6, bottom: 14 })
        .width('100%')

      Row({ space: 10 }) {
        Column() {
          Image($rawfile('media/piano.png'))
            .width('100%')
            .aspectRatio(1.52)
            .objectFit(ImageFit.Cover)
            .borderRadius(4)
          Text('Vintage piano')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .padding(8)
        .backgroundColor('#F5F7FA')
        .borderRadius(9)
        .onClick(() => {
          this.insertImage('piano.png', 'Vintage orange piano');
        })

        Column() {
          Image($rawfile('media/vinyl.png'))
            .width('100%')
            .aspectRatio(1.52)
            .objectFit(ImageFit.Cover)
            .borderRadius(4)
          Text('Vinyl record')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .padding(8)
        .backgroundColor('#F5F7FA')
        .borderRadius(9)
        .onClick(() => {
          this.insertImage('vinyl.png', 'Vinyl record on a turntable');
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row() {
        AppButton({
          label: 'Cancel',
          kind: 'outline',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 16 })
    }
    .width(dialogWidth(460))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

@ComponentV2
struct ResetConfirmDialog {
  private restore(): void {
    appStore.resetDemo();
    uiStore.editorLayout = uiStore.canShowSplit ? EditorLayout.SPLIT : EditorLayout.PREVIEW;
    uiStore.closeDialog();
    if (uiStore.usesMobileShell) {
      uiStore.mobilePane = MobilePane.NOTE;
    }
  }

  build() {
    Column() {
      Row() {
        Text('Restore sample notes?')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Blank()
        AppIconButton({
          icon: 'close',
          buttonSize: 30,
          iconSize: 18,
          color: AppColors.textMuted,
          label: 'Close',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('This replaces every notebook, note and tag on this device with the original sample workspace. This cannot be undone.')
        .fontSize(14)
        .lineHeight(21)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 12, bottom: 6 })
        .width('100%')

      Row({ space: 8 }) {
        AppButton({
          label: 'Cancel',
          kind: 'outline',
          onTap: () => {
            uiStore.closeDialog();
          }
        })
        AppButton({
          label: 'Restore',
          kind: 'danger',
          onTap: () => {
            this.restore();
          }
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .margin({ top: 18 })
    }
    .width(dialogWidth(430))
    .padding(22)
    .backgroundColor(AppColors.white)
    .borderRadius(14)
    .shadow({ radius: 32, color: '#33000000', offsetX: 0, offsetY: 12 })
    .onClick(() => {
    })
  }
}

/**
 * Single overlay host for every dialog so the page root only needs to mount one
 * layer above its shell and drawer.
 */
@ComponentV2
export struct DialogHost {
  build() {
    if (uiStore.dialog !== DialogType.NONE) {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(AppColors.scrim)
          .onClick(() => {
            uiStore.closeDialog();
          })

        if (uiStore.dialog === DialogType.NEW_NOTEBOOK) {
          NewNotebookDialog()
        } else if (uiStore.dialog === DialogType.TAGS) {
          TagEditorDialog()
        } else if (uiStore.dialog === DialogType.NOTE_INFO) {
          NoteInfoDialog()
        } else if (uiStore.dialog === DialogType.MOVE_NOTE) {
          MoveNoteDialog()
        } else if (uiStore.dialog === DialogType.DELETE_NOTE) {
          DeleteNoteDialog()
        } else if (uiStore.dialog === DialogType.SETTINGS) {
          SettingsDialog()
        } else if (uiStore.dialog === DialogType.LINK) {
          LinkDialog()
        } else if (uiStore.dialog === DialogType.IMAGE_INSERT) {
          ImageInsertDialog()
        } else if (uiStore.dialog === DialogType.RESET_CONFIRM) {
          ResetConfirmDialog()
        }
      }
      .width('100%')
      .height('100%')
    }
  }
}
