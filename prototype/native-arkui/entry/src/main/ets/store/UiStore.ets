import { AppMetrics } from '../core/Theme';
import { appStore } from './AppStore';

export enum DialogType {
  NONE = 'none',
  NEW_NOTEBOOK = 'newNotebook',
  TAGS = 'tags',
  NOTE_INFO = 'noteInfo',
  MOVE_NOTE = 'moveNote',
  DELETE_NOTE = 'deleteNote',
  SETTINGS = 'settings',
  LINK = 'link',
  IMAGE_INSERT = 'imageInsert',
  RESET_CONFIRM = 'resetConfirm'
}

export enum MobilePane {
  NOTE = 'note',
  LIST = 'list'
}

/** Desktop-like editor arrangement. Phones fall back to PREVIEW when SPLIT is chosen. */
export enum EditorLayout {
  SPLIT = 'split',
  SOURCE = 'source',
  PREVIEW = 'preview'
}

const RAIL_WIDTH: number = 56;
const TABLET_NOTE_LIST_WIDTH: number = 260;
const DESKTOP_SPLIT_MIN_WIDTH: number = 560;
const TABLET_SPLIT_MIN_WIDTH: number = 760;

/**
 * Responsive layout, navigation and overlay state. Kept separate from the
 * persisted workspace so transient UI choices never pollute the note data.
 */
@ObservedV2
export class UiStore {
  @Trace width: number = 1280;
  @Trace height: number = 800;
  @Trace measured: boolean = false;
  /** Runtime device class reported by deviceInfo: phone, tablet, 2in1 or auto. */
  @Trace deviceClass: string = 'auto';
  @Trace drawerOpen: boolean = false;
  @Trace focusMode: boolean = false;
  @Trace editorLayout: EditorLayout = EditorLayout.SPLIT;
  @Trace mobilePane: MobilePane = MobilePane.NOTE;
  @Trace dialog: DialogType = DialogType.NONE;
  @Trace dialogNoteId: string = '';
  @Trace dialogData: string = '';

  updateSize(width: number, height: number): void {
    if (Number.isNaN(width) || width <= 0) {
      return;
    }
    this.width = width;
    if (!Number.isNaN(height) && height > 0) {
      this.height = height;
    }
    this.applyShellConstraints();
    this.measured = true;
  }

  setDeviceClass(value: string): void {
    if (value !== 'phone' && value !== 'tablet' && value !== '2in1') {
      this.deviceClass = 'auto';
    } else {
      this.deviceClass = value;
    }
    this.applyShellConstraints();
  }

  private applyShellConstraints(): void {
    if (this.usesDesktopShell) {
      this.drawerOpen = false;
    } else {
      this.focusMode = false;
    }
  }

  /**
   * The desktop shell is reserved for 2-in-1 (and preview/unknown) devices at
   * >= 1000 vp. Tablets get the rail/list/editor shell at >= 680 vp; phones
   * always keep the single-pane mobile shell, even in landscape.
   */
  get usesDesktopShell(): boolean {
    if (this.deviceClass === 'phone' || this.deviceClass === 'tablet') {
      return false;
    }
    return this.width >= AppMetrics.desktopBreakpoint;
  }

  get usesTabletShell(): boolean {
    if (this.deviceClass === 'phone' || this.usesDesktopShell) {
      return false;
    }
    return this.width >= AppMetrics.tabletBreakpoint;
  }

  get usesMobileShell(): boolean {
    return !this.usesDesktopShell && !this.usesTabletShell;
  }

  /**
   * Windows-style menu strip for the desktop-capable shells. It follows
   * Joplin's Windows layout on 2-in-1 and preview builds, while real tablets
   * and phones keep their touch/mobile shells. A 2-in-1 window that is too
   * narrow for the desktop shell uses the tablet shell and keeps the menu;
   * the strip only disappears once the window falls back to the phone shell.
   */
  get showsDesktopMenu(): boolean {
    if (this.deviceClass === 'phone' || this.deviceClass === 'tablet') {
      return false;
    }
    return !this.usesMobileShell;
  }

  /** True when the desktop shell has collapsed both side panes. */
  get desktopFocusActive(): boolean {
    return this.usesDesktopShell && this.focusMode && appStore.selectedNote() !== null;
  }

  get sidebarWidth(): number {
    if (!this.usesDesktopShell || this.desktopFocusActive) {
      return 0;
    }
    return Math.max(180, Math.min(232, this.width * 0.098));
  }

  get paneGapWidth(): number {
    if (!this.usesDesktopShell || this.desktopFocusActive) {
      return 0;
    }
    return AppMetrics.paneGap;
  }

  get railWidth(): number {
    return this.usesTabletShell ? RAIL_WIDTH : 0;
  }

  get noteListWidth(): number {
    if (this.usesDesktopShell && !this.desktopFocusActive) {
      return Math.max(250, Math.min(350, this.width * 0.167));
    }
    if (this.usesTabletShell) {
      return TABLET_NOTE_LIST_WIDTH;
    }
    return 0;
  }

  get editorWidth(): number {
    if (this.usesMobileShell || this.desktopFocusActive) {
      return this.width;
    }
    const consumed = this.sidebarWidth + this.paneGapWidth + this.railWidth + this.noteListWidth;
    return Math.max(280, this.width - consumed);
  }

  get editorPadding(): number {
    if (this.usesDesktopShell) {
      return 22;
    }
    if (this.usesTabletShell) {
      return 18;
    }
    return 16;
  }

  get previewPadding(): number {
    if (this.usesMobileShell) {
      return 16;
    }
    return 18;
  }

  get canShowSplit(): boolean {
    if (this.usesDesktopShell) {
      return this.editorWidth >= DESKTOP_SPLIT_MIN_WIDTH;
    }
    if (this.usesTabletShell) {
      return this.editorWidth >= TABLET_SPLIT_MIN_WIDTH;
    }
    return false;
  }

  /** SPLIT degrades to PREVIEW on phones and narrow tablet windows. */
  get effectiveLayout(): EditorLayout {
    if (this.editorLayout === EditorLayout.SPLIT && !this.canShowSplit) {
      return EditorLayout.PREVIEW;
    }
    return this.editorLayout;
  }

  get showsSource(): boolean {
    return this.effectiveLayout === EditorLayout.SPLIT || this.effectiveLayout === EditorLayout.SOURCE;
  }

  get showsPreview(): boolean {
    return this.effectiveLayout === EditorLayout.SPLIT || this.effectiveLayout === EditorLayout.PREVIEW;
  }

  get splitPaneWidth(): number {
    if (this.effectiveLayout === EditorLayout.SPLIT) {
      return Math.max(180, (this.editorWidth - 1) / 2);
    }
    return this.editorWidth;
  }

  get previewContentWidth(): number {
    return Math.max(140, this.splitPaneWidth - this.previewPadding * 2);
  }

  get showEditorMeta(): boolean {
    return (this.usesDesktopShell || this.usesTabletShell) && this.editorWidth >= 620;
  }

  setEditorLayout(layout: EditorLayout): void {
    this.editorLayout = layout;
  }

  /** Toolbar "M↓": show or hide the Markdown source view. */
  toggleSourcePane(): void {
    if (this.effectiveLayout === EditorLayout.PREVIEW) {
      this.editorLayout = this.canShowSplit ? EditorLayout.SPLIT : EditorLayout.SOURCE;
    } else {
      this.editorLayout = EditorLayout.PREVIEW;
    }
  }

  /** Toolbar pencil: expand the source pane or return to split/preview. */
  toggleSourceWidth(): void {
    if (this.effectiveLayout === EditorLayout.SOURCE) {
      this.editorLayout = this.canShowSplit ? EditorLayout.SPLIT : EditorLayout.PREVIEW;
    } else {
      this.editorLayout = EditorLayout.SOURCE;
    }
  }

  /** Phone app-bar edit affordance: preview <-> editor. */
  toggleEditing(): void {
    if (this.effectiveLayout === EditorLayout.PREVIEW) {
      this.editorLayout = EditorLayout.SOURCE;
    } else {
      this.editorLayout = EditorLayout.PREVIEW;
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation helpers
  // ---------------------------------------------------------------------------

  pickAllNotes(): void {
    appStore.selectAllNotes();
    this.drawerOpen = false;
    this.leaveMobileNote();
  }

  pickNotebook(notebookId: string): void {
    appStore.selectNotebook(notebookId);
    this.drawerOpen = false;
    this.leaveMobileNote();
  }

  pickTag(tag: string): void {
    appStore.selectTag(tag);
    this.drawerOpen = false;
    this.leaveMobileNote();
  }

  private leaveMobileNote(): void {
    if (this.usesMobileShell) {
      this.mobilePane = MobilePane.LIST;
      this.editorLayout = EditorLayout.PREVIEW;
    }
  }

  openNoteFromList(noteId: string): void {
    appStore.selectNote(noteId);
    this.drawerOpen = false;
    if (this.usesMobileShell) {
      this.mobilePane = MobilePane.NOTE;
      this.editorLayout = EditorLayout.PREVIEW;
    }
  }

  showNoteList(): void {
    this.mobilePane = MobilePane.LIST;
    this.editorLayout = EditorLayout.PREVIEW;
  }

  newNote(isTodo: boolean = false): void {
    appStore.createNote(isTodo);
    this.drawerOpen = false;
    this.editorLayout = this.canShowSplit ? EditorLayout.SPLIT : EditorLayout.SOURCE;
    if (this.usesMobileShell) {
      this.mobilePane = MobilePane.NOTE;
    }
  }

  toggleFocusMode(): void {
    if (!this.usesDesktopShell) {
      return;
    }
    this.focusMode = !this.focusMode;
  }

  // ---------------------------------------------------------------------------
  // Overlays
  // ---------------------------------------------------------------------------

  openDrawer(): void {
    this.drawerOpen = true;
  }

  closeDrawer(): void {
    this.drawerOpen = false;
  }

  openDialog(type: DialogType, noteId: string = '', data: string = ''): void {
    this.dialog = type;
    this.dialogNoteId = noteId;
    this.dialogData = data;
  }

  closeDialog(): void {
    this.dialog = DialogType.NONE;
    this.dialogNoteId = '';
    this.dialogData = '';
  }

  openSettings(): void {
    this.drawerOpen = false;
    this.openDialog(DialogType.SETTINGS);
  }

  openTagsForSelected(): void {
    const note = appStore.selectedNote();
    if (note !== null) {
      this.openDialog(DialogType.TAGS, note.id);
    }
  }

  openNoteInfo(): void {
    const note = appStore.selectedNote();
    if (note !== null) {
      this.openDialog(DialogType.NOTE_INFO, note.id);
    }
  }

  openLink(url: string): void {
    this.openDialog(DialogType.LINK, '', url);
  }

  /**
   * Handles the system back gesture / button on the entry page. Returns true
   * when the app consumed the event.
   */
  handleBack(): boolean {
    if (this.dialog !== DialogType.NONE) {
      this.closeDialog();
      return true;
    }
    if (this.drawerOpen) {
      this.drawerOpen = false;
      return true;
    }
    if (this.effectiveLayout === EditorLayout.SOURCE) {
      this.editorLayout = this.canShowSplit ? EditorLayout.SPLIT : EditorLayout.PREVIEW;
      return true;
    }
    if (this.usesDesktopShell && this.focusMode) {
      this.focusMode = false;
      return true;
    }
    if (this.usesMobileShell && this.mobilePane === MobilePane.NOTE) {
      this.mobilePane = MobilePane.LIST;
      this.editorLayout = EditorLayout.PREVIEW;
      return true;
    }
    return false;
  }
}

export const uiStore: UiStore = new UiStore();
