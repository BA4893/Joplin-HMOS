import { AppColors, AppMetrics } from '../core/Theme';
import { formatNoteDate } from '../core/TimeFormat';
import {
  MarkdownEditResult,
  appendMarkdownCommand,
  applyMarkdownCommand
} from '../core/MarkdownEditing';
import { Note } from '../model/Models';
import { appStore } from '../store/AppStore';
import { DialogType, EditorLayout, uiStore } from '../store/UiStore';
import { AppButton } from './AppButton';
import { AppIcon } from './AppIcon';
import { AppIconButton } from './AppIconButton';
import { AppMenuButton } from './AppMenuButton';
import { NoteBodyView } from './MarkdownBody';
import { noteMenuItems } from './NoteMenuItems';
import { TagsBar } from './TagsBar';

/**
 * Joplin's editor surface. On wide windows the default layout is the Markdown
 * source pane beside a rendered preview (split view); the same component also
 * handles source-only, preview-only and the phone's editing layout.
 */
@ComponentV2
export struct NoteEditorPane {
  private bodyController: TextAreaController = new TextAreaController();
  @Local selectionStart: number = 0;
  @Local selectionEnd: number = 0;

  private note(): Note | null {
    return appStore.selectedNote();
  }

  private currentId(): string {
    const note = this.note();
    return note === null ? '' : note.id;
  }

  private titleText(): string {
    const note = this.note();
    return note === null ? '' : note.title;
  }

  private bodyText(): string {
    const note = this.note();
    return note === null ? '' : note.body;
  }

  private dateText(): string {
    const note = this.note();
    return note === null ? '' : formatNoteDate(note.updatedAt);
  }

  private pinnedNote(): boolean {
    const note = this.note();
    return note !== null && note.isPinned;
  }

  private showToolbar(): boolean {
    return !uiStore.usesMobileShell || uiStore.effectiveLayout === EditorLayout.SOURCE;
  }

  private noteMenu(): MenuElement[] {
    const note = this.note();
    return note === null ? [] : noteMenuItems(note);
  }

  private focusBody(): void {
    try {
      this.getUIContext().getFocusController().requestFocus('joplin-note-body');
    } catch (error) {
      // Focus is a convenience; the note remains editable when the context is not ready.
    }
  }

  private focusSourceLater(): void {
    setTimeout(() => {
      this.focusBody();
    }, 70);
  }

  private restoreSelectionLater(): void {
    setTimeout(() => {
      try {
        this.bodyController.setTextSelection(this.selectionStart, this.selectionEnd);
      } catch (error) {
        // Selection restoration is best-effort.
      }
      this.focusBody();
    }, 80);
  }

  private toggleSourcePane(): void {
    uiStore.toggleSourcePane();
    if (uiStore.showsSource) {
      this.focusSourceLater();
    }
  }

  private toggleSourceWidth(): void {
    uiStore.toggleSourceWidth();
    if (uiStore.showsSource) {
      this.focusSourceLater();
    }
  }

  private applyCommand(command: string): void {
    const note = this.note();
    if (note === null) {
      return;
    }
    if (command === 'image') {
      uiStore.openDialog(DialogType.IMAGE_INSERT, note.id);
      return;
    }

    const hadSource = uiStore.showsSource;
    const useSelection = hadSource && (this.selectionStart > 0 || this.selectionEnd > 0);
    const result: MarkdownEditResult = useSelection ?
      applyMarkdownCommand(note.body, this.selectionStart, this.selectionEnd, command) :
      appendMarkdownCommand(note.body, command);

    if (!hadSource) {
      uiStore.editorLayout = uiStore.canShowSplit ? EditorLayout.SPLIT : EditorLayout.SOURCE;
    }
    this.selectionStart = result.selectionStart;
    this.selectionEnd = result.selectionEnd;
    appStore.updateNoteBody(note.id, result.body);
    this.restoreSelectionLater();
  }

  @Builder
  toolbarButton(icon: string, label: string, command: string) {
    AppIconButton({
      icon: icon,
      buttonSize: 36,
      iconSize: 22,
      color: AppColors.textSecondary,
      hoverBg: '#E8EAED',
      label: label,
      onTap: () => {
        this.applyCommand(command);
      }
    })
  }

  @Builder
  modeControl() {
    Row() {
      Row() {
        Text('M↓')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(uiStore.showsSource ? AppColors.white : '#737982')
      }
      .height(28)
      .padding({ left: 8, right: 6 })
      .backgroundColor(uiStore.showsSource ? '#596271' : '#F7F8FA')
      .onClick(() => {
        this.toggleSourcePane();
      })
      .accessibilityText('Toggle Markdown source pane')

      Column()
        .width(1)
        .height(28)
        .backgroundColor('#C9CDD4')

      Row() {
        AppIcon({
          name: 'edit',
          iconSize: 16,
          color: uiStore.effectiveLayout === EditorLayout.SOURCE ? AppColors.white : '#7D838C'
        })
      }
      .width(31)
      .height(28)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(uiStore.effectiveLayout === EditorLayout.SOURCE ? '#596271' : '#F7F8FA')
      .onClick(() => {
        this.toggleSourceWidth();
      })
      .accessibilityText('Expand or split the editor')
    }
    .height(30)
    .border({ width: 1, color: '#C4C9D0' })
    .borderRadius(4)
    .clip(true)
  }

  @Builder
  editorHeader() {
    Row() {
      TextInput({ text: this.titleText(), placeholder: 'Untitled' })
        .id('joplin-note-title')
        .placeholderColor(AppColors.placeholder)
        .fontSize(uiStore.usesMobileShell ? 20 : 22)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .backgroundColor(AppColors.transparent)
        .border({ width: 0 })
        .borderRadius(0)
        .padding(0)
        .height(38)
        .layoutWeight(1)
        .caretColor(AppColors.accent)
        .enterKeyType(EnterKeyType.Done)
        .onChange((value: string) => {
          appStore.updateNoteTitle(this.currentId(), value);
        })

      if (uiStore.showEditorMeta) {
        Row({ space: 7 }) {
          Text(this.dateText())
            .fontSize(13)
            .fontColor(AppColors.textMuted)
            .maxLines(1)

          Row() {
            AppIcon({ name: 'language', iconSize: 21, color: AppColors.textMuted })
            Text('en')
              .fontSize(13)
              .fontColor(AppColors.textMuted)
              .margin({ left: 3 })
          }
          .accessibilityText('Language: English')

          Row() {
            AppIcon({ name: 'notifications_none', iconSize: 21, color: AppColors.textMuted })
          }
          .accessibilityText('Reminders are not configured')

          if (this.pinnedNote()) {
            Row() {
              AppIcon({ name: 'push_pin', iconSize: 18, color: AppColors.accent })
            }
          }

          AppIconButton({
            icon: 'info',
            buttonSize: 30,
            iconSize: 19,
            color: AppColors.textMuted,
            hoverBg: '#EEF0F2',
            label: 'Note info',
            onTap: () => {
              uiStore.openNoteInfo();
            }
          })
        }
      }
    }
    .width('100%')
    .padding({
      left: uiStore.editorPadding,
      right: uiStore.editorPadding,
      top: 10,
      bottom: 6
    })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  editorToolbar() {
    Row() {
      Scroll() {
        Row() {
          if (uiStore.usesDesktopShell) {
            AppIconButton({
              icon: 'open_in_new',
              buttonSize: 36,
              iconSize: 22,
              color: AppColors.textSecondary,
              hoverBg: '#E8EAED',
              active: uiStore.focusMode,
              label: 'Toggle focus mode',
              onTap: () => {
                uiStore.toggleFocusMode();
              }
            })
            Divider()
              .vertical(true)
              .height(22)
              .color('#D5D8DD')
              .margin({ left: 4, right: 4 })
          }

          Row({ space: 1 }) {
            this.toolbarButton('format_bold', 'Bold', 'bold')
            this.toolbarButton('format_italic', 'Italic', 'italic')
            this.toolbarButton('format_strikethrough', 'Strikethrough', 'strike')
          }

          Divider()
            .vertical(true)
            .height(22)
            .color('#D5D8DD')
            .margin({ left: 4, right: 4 })

          Row({ space: 1 }) {
            this.toolbarButton('link', 'Insert link', 'link')
            this.toolbarButton('code', 'Inline code', 'code')
            this.toolbarButton('data_object', 'Code block', 'codeblock')
            this.toolbarButton('image', 'Insert image', 'image')
          }

          Divider()
            .vertical(true)
            .height(22)
            .color('#D5D8DD')
            .margin({ left: 4, right: 4 })

          Row({ space: 1 }) {
            this.toolbarButton('format_list_bulleted', 'Bulleted list', 'bullet')
            this.toolbarButton('format_list_numbered', 'Numbered list', 'numbered')
            this.toolbarButton('checklist', 'Checklist', 'checklist')
            this.toolbarButton('format_size', 'Heading', 'heading')
            this.toolbarButton('table_rows', 'Insert table', 'table')
          }

          Divider()
            .vertical(true)
            .height(22)
            .color('#D5D8DD')
            .margin({ left: 4, right: 4 })

          AppMenuButton({
            icon: 'more_horiz',
            buttonSize: 36,
            iconSize: 22,
            color: AppColors.textSecondary,
            hoverBg: '#E8EAED',
            label: 'Note actions',
            items: this.noteMenu()
          })
        }
        .height(AppMetrics.toolbarHeight)
        .alignItems(VerticalAlign.Center)
        .padding({ left: Math.max(2, uiStore.editorPadding - 8), right: 8 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.None)
      .layoutWeight(1)
      .height(AppMetrics.toolbarHeight)

      Row() {
        this.modeControl()
      }
      .height(AppMetrics.toolbarHeight)
      .alignItems(VerticalAlign.Center)
      .padding({ left: 8, right: uiStore.editorPadding })
    }
    .width('100%')
    .height(AppMetrics.toolbarHeight)
    .backgroundColor(AppColors.toolbarBg)
  }

  @Builder
  sourceEditor() {
    TextArea({
      text: this.bodyText(),
      placeholder: 'Write in Markdown...',
      controller: this.bodyController
    })
      .id('joplin-note-body')
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(AppColors.editorBg)
      .borderRadius(0)
      .padding({
        left: uiStore.editorPadding,
        right: uiStore.editorPadding,
        top: 10,
        bottom: 12
      })
      .fontSize(uiStore.usesMobileShell ? 14.5 : 15)
      .fontColor(AppColors.textPrimary)
      .lineHeight(uiStore.usesMobileShell ? 24 : 26)
      .placeholderColor(AppColors.placeholder)
      .caretColor(AppColors.accent)
      .onChange((value: string) => {
        appStore.updateNoteBody(this.currentId(), value);
      })
      .onTextSelectionChange((start: number, end: number) => {
        this.selectionStart = start;
        this.selectionEnd = end;
      })
  }

  @Builder
  previewBody() {
    Scroll() {
      NoteBodyView({
        noteId: this.currentId(),
        markdown: this.bodyText(),
        contentWidth: uiStore.previewContentWidth,
        horizontalPadding: uiStore.previewPadding
      })
    }
    .width('100%')
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
  }

  @Builder
  editorBody() {
    if (uiStore.effectiveLayout === EditorLayout.SPLIT) {
      Row() {
        Column() {
          this.sourceEditor()
          TagsBar({ horizontalPadding: uiStore.editorPadding })
        }
        .layoutWeight(1)
        .height('100%')

        Divider()
          .vertical(true)
          .height('100%')
          .color(AppColors.lineStrong)
          .strokeWidth(1)

        Column() {
          this.previewBody()
        }
        .layoutWeight(1)
        .height('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .alignItems(VerticalAlign.Top)
    } else if (uiStore.effectiveLayout === EditorLayout.SOURCE) {
      Column() {
        this.sourceEditor()
        TagsBar({ horizontalPadding: uiStore.editorPadding })
      }
      .width('100%')
      .layoutWeight(1)
    } else {
      Column() {
        this.previewBody()
        TagsBar({ horizontalPadding: uiStore.editorPadding })
      }
      .width('100%')
      .layoutWeight(1)
    }
  }

  @Builder
  emptyEditor() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        AppIcon({ name: 'notes', iconSize: 30, color: AppColors.textMuted })
      }
      .width(64)
      .height(64)
      .backgroundColor('#EFF2F5')
      .borderRadius(32)

      Text('No note selected')
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .margin({ top: 16 })

      Text('Choose a note from the list, or create a new one. Notes are kept on this device.')
        .fontSize(13)
        .lineHeight(20)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)
        .margin({ top: 8, left: 32, right: 32 })

      Row() {
        AppButton({
          label: 'New note',
          kind: 'primary',
          onTap: () => {
            uiStore.newNote();
          }
        })
      }
      .margin({ top: 18 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(AppColors.editorBg)
  }

  build() {
    if (this.note() === null) {
      this.emptyEditor()
    } else {
      Column() {
        this.editorHeader()

        if (this.showToolbar()) {
          this.editorToolbar()
        }

        this.editorBody()
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.editorBg)
    }
  }
}
