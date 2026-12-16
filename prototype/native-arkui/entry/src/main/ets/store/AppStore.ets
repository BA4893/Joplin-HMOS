import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Note, Notebook, SortMode, TagCount, cloneNote, cloneNotebook } from '../model/Models';
import { createSeedNotebooks, createSeedNotes } from '../model/SeedData';
import { toggleChecklistAtLine } from '../core/MarkdownParser';

interface StoredState {
  version: number;
  notes: Note[];
  notebooks: Notebook[];
  selectedNoteId: string;
  selectedNotebookId: string;
  selectedTag: string;
  sortMode: string;
  sortReversed: boolean;
  hideCompleted: boolean;
  expandedNotebookIds: string[];
  lastSavedAt: number;
}

const PREFS_NAME: string = 'joplin_workspace';
const STORAGE_KEY: string = 'workspace_v2';
const STATE_VERSION: number = 2;
const FLUSH_DELAY_MS: number = 420;

/**
 * Local-first workspace store. Every mutation replaces the observable arrays
 * and schedules an ArkData Preferences flush, so the UI and the on-device copy
 * always describe the same state. There are no hidden network calls.
 */
@ObservedV2
export class AppStore {
  @Trace ready: boolean = false;
  @Trace notebooks: Notebook[] = [];
  @Trace notes: Note[] = [];
  @Trace selectedNoteId: string = '';
  @Trace selectedNotebookId: string = '';
  @Trace selectedTag: string = '';
  @Trace query: string = '';
  @Trace sortMode: SortMode = SortMode.UPDATED;
  @Trace sortReversed: boolean = false;
  @Trace hideCompleted: boolean = false;
  @Trace expandedNotebookIds: string[] = [];
  @Trace saving: boolean = false;
  @Trace storageMode: string = 'memory';
  @Trace storageError: string = '';
  @Trace lastSavedAt: number = 0;

  private prefs: preferences.Preferences | null = null;
  private flushTimer: number = -1;

  initialize(context: common.UIAbilityContext): void {
    if (this.ready) {
      return;
    }

    let loaded = false;
    try {
      const prefs = preferences.getPreferencesSync(context, { name: PREFS_NAME });
      this.prefs = prefs;
      this.storageMode = 'ArkData Preferences';
      const raw = String(prefs.getSync(STORAGE_KEY, ''));
      if (raw.length > 0) {
        try {
          const stored = JSON.parse(raw) as StoredState;
          if (stored.notes.length >= 0 && stored.notebooks.length >= 0) {
            this.applyStoredState(stored);
            loaded = true;
          }
        } catch (parseError) {
          this.storageError = 'Saved workspace could not be read, sample data was restored';
          loaded = false;
        }
      }
    } catch (error) {
      this.prefs = null;
      this.storageMode = 'memory';
      this.storageError = 'Preferences unavailable, notes will be kept in memory';
    }

    if (!loaded) {
      this.seedDefaults();
    }
    this.validateSelections();
    this.ensureSelectedNote(true);
    this.ready = true;

    if (!loaded) {
      this.persistNow();
    }
  }

  /**
   * Fallback for previewers without an ability context. The workspace still
   * opens with the sample data, but will not survive a relaunch.
   */
  initializeInMemory(): void {
    if (this.ready) {
      return;
    }
    this.seedDefaults();
    this.validateSelections();
    this.ensureSelectedNote(true);
    this.storageMode = 'memory';
    this.storageError = 'No app context available; changes will not be persisted';
    this.ready = true;
  }

  private applyStoredState(stored: StoredState): void {
    const notebooks: Notebook[] = [];
    for (let i = 0; i < stored.notebooks.length; i++) {
      notebooks.push(cloneNotebook(stored.notebooks[i]));
    }
    const notes: Note[] = [];
    for (let i = 0; i < stored.notes.length; i++) {
      notes.push(cloneNote(stored.notes[i]));
    }
    this.notebooks = notebooks;
    this.notes = notes;
    this.selectedNoteId = stored.selectedNoteId;
    this.selectedNotebookId = stored.selectedNotebookId;
    this.selectedTag = stored.selectedTag;
    this.sortMode = this.parseSortMode(stored.sortMode);
    this.sortReversed = stored.sortReversed === true;
    this.hideCompleted = stored.hideCompleted;
    this.expandedNotebookIds = stored.expandedNotebookIds ? stored.expandedNotebookIds.slice() : [];
    this.lastSavedAt = stored.lastSavedAt > 0 ? stored.lastSavedAt : 0;
    this.saving = false;
  }

  private seedDefaults(): void {
    this.notebooks = createSeedNotebooks();
    this.notes = createSeedNotes();
    this.selectedNoteId = 'note_joplin_in_joplin';
    this.selectedNotebookId = 'nb_vault';
    this.selectedTag = '';
    this.query = '';
    this.sortMode = SortMode.UPDATED;
    this.sortReversed = false;
    this.hideCompleted = false;
    this.expandedNotebookIds = [];
    this.saving = false;
  }

  private parseSortMode(raw: string): SortMode {
    if (raw === SortMode.TITLE) {
      return SortMode.TITLE;
    }
    if (raw === SortMode.CREATED) {
      return SortMode.CREATED;
    }
    return SortMode.UPDATED;
  }

  private validateSelections(): void {
    if (this.selectedNotebookId !== '' && this.notebookById(this.selectedNotebookId) === null) {
      this.selectedNotebookId = '';
    }
    if (this.selectedTag !== '' && this.tagCount(this.selectedTag) === 0) {
      this.selectedTag = '';
    }
    if (this.selectedNoteId !== '' && this.noteById(this.selectedNoteId) === null) {
      this.selectedNoteId = '';
    }
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  private buildStoredState(): StoredState {
    return {
      version: STATE_VERSION,
      notes: this.notes,
      notebooks: this.notebooks,
      selectedNoteId: this.selectedNoteId,
      selectedNotebookId: this.selectedNotebookId,
      selectedTag: this.selectedTag,
      sortMode: this.sortMode,
      sortReversed: this.sortReversed,
      hideCompleted: this.hideCompleted,
      expandedNotebookIds: this.expandedNotebookIds,
      lastSavedAt: this.lastSavedAt
    };
  }

  private schedulePersist(): void {
    this.saving = true;
    if (this.flushTimer >= 0) {
      clearTimeout(this.flushTimer);
    }
    this.flushTimer = setTimeout(() => {
      this.flushTimer = -1;
      this.persistNow();
    }, FLUSH_DELAY_MS);
  }

  persistNow(): void {
    if (this.flushTimer >= 0) {
      clearTimeout(this.flushTimer);
      this.flushTimer = -1;
    }
    const prefs = this.prefs;
    if (prefs === null) {
      this.saving = false;
      return;
    }
    try {
      prefs.putSync(STORAGE_KEY, JSON.stringify(this.buildStoredState()));
      prefs.flushSync();
      this.lastSavedAt = Date.now();
      this.storageError = '';
      this.saving = false;
    } catch (error) {
      this.storageError = 'Unable to save the workspace: ' + String(error);
      this.saving = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Read helpers
  // ---------------------------------------------------------------------------

  noteById(noteId: string): Note | null {
    for (let i = 0; i < this.notes.length; i++) {
      if (this.notes[i].id === noteId) {
        return this.notes[i];
      }
    }
    return null;
  }

  notebookById(notebookId: string): Notebook | null {
    for (let i = 0; i < this.notebooks.length; i++) {
      if (this.notebooks[i].id === notebookId) {
        return this.notebooks[i];
      }
    }
    return null;
  }

  selectedNote(): Note | null {
    if (this.selectedNoteId === '') {
      return null;
    }
    return this.noteById(this.selectedNoteId);
  }

  topLevelNotebooks(): Notebook[] {
    const result: Notebook[] = [];
    for (let i = 0; i < this.notebooks.length; i++) {
      if (this.notebooks[i].parentId === '') {
        result.push(this.notebooks[i]);
      }
    }
    return result;
  }

  childNotebooks(parentId: string): Notebook[] {
    const result: Notebook[] = [];
    for (let i = 0; i < this.notebooks.length; i++) {
      if (this.notebooks[i].parentId === parentId) {
        result.push(this.notebooks[i]);
      }
    }
    return result;
  }

  descendantNotebookIds(rootId: string): string[] {
    const ids: string[] = [rootId];
    let cursor = 0;
    while (cursor < ids.length) {
      const current = ids[cursor];
      cursor++;
      for (let i = 0; i < this.notebooks.length; i++) {
        const candidate = this.notebooks[i];
        if (candidate.parentId === current && !ids.includes(candidate.id)) {
          ids.push(candidate.id);
        }
      }
    }
    return ids;
  }

  notebookCount(notebookId: string): number {
    const scope = this.descendantNotebookIds(notebookId);
    let count = 0;
    for (let i = 0; i < this.notes.length; i++) {
      if (scope.includes(this.notes[i].notebookId)) {
        count++;
      }
    }
    return count;
  }

  notebookTitle(notebookId: string): string {
    const notebook = this.notebookById(notebookId);
    return notebook === null ? 'Notebook' : notebook.title;
  }

  notebookPath(notebookId: string): string {
    const names: string[] = [];
    let current = this.notebookById(notebookId);
    let guard = 0;
    while (current !== null && guard < 24) {
      names.unshift(current.title);
      current = current.parentId === '' ? null : this.notebookById(current.parentId);
      guard++;
    }
    if (names.length === 0) {
      return 'No notebook';
    }
    return names.join(' / ');
  }

  hasTag(note: Note, tag: string): boolean {
    const wanted = tag.toLowerCase();
    for (let i = 0; i < note.tags.length; i++) {
      if (note.tags[i].toLowerCase() === wanted) {
        return true;
      }
    }
    return false;
  }

  tagCount(tag: string): number {
    const wanted = tag.toLowerCase();
    let count = 0;
    for (let i = 0; i < this.notes.length; i++) {
      const tags = this.notes[i].tags;
      for (let j = 0; j < tags.length; j++) {
        if (tags[j].toLowerCase() === wanted) {
          count++;
          break;
        }
      }
    }
    return count;
  }

  allTags(): TagCount[] {
    const result: TagCount[] = [];
    for (let i = 0; i < this.notes.length; i++) {
      const tags = this.notes[i].tags;
      for (let j = 0; j < tags.length; j++) {
        const name = tags[j];
        let found = false;
        for (let k = 0; k < result.length; k++) {
          if (result[k].name.toLowerCase() === name.toLowerCase()) {
            result[k].count++;
            found = true;
            break;
          }
        }
        if (!found) {
          result.push({ name: name, count: 1 });
        }
      }
    }
    result.sort((left: TagCount, right: TagCount): number => {
      return left.name.toLowerCase().localeCompare(right.name.toLowerCase());
    });
    return result;
  }

  contextTitle(): string {
    if (this.query.trim().length > 0) {
      return 'Search';
    }
    if (this.selectedTag !== '') {
      return '#' + this.selectedTag;
    }
    if (this.selectedNotebookId !== '') {
      return this.notebookTitle(this.selectedNotebookId);
    }
    return 'All notes';
  }

  noteCountLabel(): string {
    const count = this.visibleNotes().length;
    return count === 1 ? '1 note' : count.toString() + ' notes';
  }

  selectedNotebookTitle(): string {
    const note = this.selectedNote();
    if (note !== null) {
      return this.notebookTitle(note.notebookId);
    }
    if (this.selectedNotebookId !== '') {
      return this.notebookTitle(this.selectedNotebookId);
    }
    return 'All notes';
  }

  // ---------------------------------------------------------------------------
  // Filtering and sorting
  // ---------------------------------------------------------------------------

  private matchesSearch(note: Note, tokens: string[]): boolean {
    for (let i = 0; i < tokens.length; i++) {
      const token = tokens[i];
      if (token.startsWith('tag:')) {
        const tag = token.substring(4);
        if (tag.length === 0 || !this.hasTag(note, tag)) {
          return false;
        }
        continue;
      }
      const haystack = (note.title + '\n' + note.body + '\n' + note.tags.join(' ') + '\n' +
        this.notebookTitle(note.notebookId)).toLowerCase();
      if (haystack.indexOf(token) < 0) {
        return false;
      }
    }
    return true;
  }

  visibleNotes(): Note[] {
    const trimmedQuery = this.query.trim().toLowerCase();
    const result: Note[] = [];

    if (trimmedQuery.length > 0) {
      const rawTokens = trimmedQuery.split(' ');
      const tokens: string[] = [];
      for (let i = 0; i < rawTokens.length; i++) {
        if (rawTokens[i].length > 0) {
          tokens.push(rawTokens[i]);
        }
      }
      for (let i = 0; i < this.notes.length; i++) {
        const note = this.notes[i];
        if (this.matchesSearch(note, tokens)) {
          result.push(note);
        }
      }
    } else {
      let scope: string[] = [];
      if (this.selectedNotebookId !== '') {
        scope = this.descendantNotebookIds(this.selectedNotebookId);
      }
      for (let i = 0; i < this.notes.length; i++) {
        const note = this.notes[i];
        if (scope.length > 0 && !scope.includes(note.notebookId)) {
          continue;
        }
        if (this.selectedTag !== '' && !this.hasTag(note, this.selectedTag)) {
          continue;
        }
        if (this.hideCompleted && note.isTodo && note.completed) {
          continue;
        }
        result.push(note);
      }
    }

    if (this.sortMode === SortMode.TITLE) {
      result.sort((left: Note, right: Note): number => {
        const compared = left.title.toLowerCase().localeCompare(right.title.toLowerCase());
        if (compared !== 0) {
          return compared;
        }
        return right.updatedAt - left.updatedAt;
      });
    } else if (this.sortMode === SortMode.CREATED) {
      result.sort((left: Note, right: Note): number => {
        if (right.createdAt !== left.createdAt) {
          return right.createdAt - left.createdAt;
        }
        return right.updatedAt - left.updatedAt;
      });
    } else {
      result.sort((left: Note, right: Note): number => {
        return right.updatedAt - left.updatedAt;
      });
    }
    if (this.sortReversed) {
      result.reverse();
    }
    return result;
  }

  private ensureSelectedNote(clearIfEmpty: boolean): void {
    const visible = this.visibleNotes();
    if (this.selectedNoteId !== '') {
      for (let i = 0; i < visible.length; i++) {
        if (visible[i].id === this.selectedNoteId) {
          return;
        }
      }
    }
    if (visible.length > 0) {
      this.selectedNoteId = visible[0].id;
    } else if (clearIfEmpty) {
      this.selectedNoteId = '';
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation and filters
  // ---------------------------------------------------------------------------

  selectNote(noteId: string): void {
    if (this.noteById(noteId) === null) {
      return;
    }
    this.selectedNoteId = noteId;
    this.schedulePersist();
  }

  selectAllNotes(): void {
    this.selectedNotebookId = '';
    this.selectedTag = '';
    this.query = '';
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  selectNotebook(notebookId: string): void {
    if (this.notebookById(notebookId) === null) {
      return;
    }
    this.selectedNotebookId = notebookId;
    this.selectedTag = '';
    this.query = '';
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  selectTag(tag: string): void {
    if (this.tagCount(tag) === 0) {
      return;
    }
    this.selectedTag = tag;
    this.selectedNotebookId = '';
    this.query = '';
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  setQuery(value: string): void {
    this.query = value;
    this.ensureSelectedNote(false);
    this.schedulePersist();
  }

  clearQuery(): void {
    this.query = '';
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  setSortMode(mode: SortMode): void {
    this.sortMode = mode;
    this.ensureSelectedNote(false);
    this.schedulePersist();
  }

  toggleSortDirection(): void {
    this.sortReversed = !this.sortReversed;
    this.ensureSelectedNote(false);
    this.schedulePersist();
  }

  setHideCompleted(value: boolean): void {
    this.hideCompleted = value;
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  toggleNotebookExpanded(notebookId: string): void {
    const next: string[] = [];
    let found = false;
    for (let i = 0; i < this.expandedNotebookIds.length; i++) {
      if (this.expandedNotebookIds[i] === notebookId) {
        found = true;
      } else {
        next.push(this.expandedNotebookIds[i]);
      }
    }
    if (!found) {
      next.push(notebookId);
    }
    this.expandedNotebookIds = next;
    this.schedulePersist();
  }

  isNotebookExpanded(notebookId: string): boolean {
    return this.expandedNotebookIds.includes(notebookId);
  }

  // ---------------------------------------------------------------------------
  // Mutations
  // ---------------------------------------------------------------------------

  private newId(prefix: string): string {
    return prefix + '_' + Date.now().toString(36) + '_' + Math.floor(Math.random() * 1000000).toString(36);
  }

  private replaceNote(updated: Note): void {
    const next: Note[] = [];
    for (let i = 0; i < this.notes.length; i++) {
      next.push(this.notes[i].id === updated.id ? updated : this.notes[i]);
    }
    this.notes = next;
  }

  private ensureDefaultNotebook(): Notebook {
    if (this.notebooks.length > 0) {
      return this.notebooks[0];
    }
    const now = Date.now();
    const created: Notebook = {
      id: this.newId('nb'),
      title: 'My notebook',
      parentId: '',
      createdAt: now,
      updatedAt: now
    };
    this.notebooks = [created];
    return created;
  }

  createNotebook(rawTitle: string): string {
    const title = rawTitle.trim().length > 0 ? rawTitle.trim() : 'New notebook';
    const now = Date.now();
    const notebook: Notebook = {
      id: this.newId('nb'),
      title: title,
      parentId: '',
      createdAt: now,
      updatedAt: now
    };
    const next = this.notebooks.slice();
    next.push(notebook);
    this.notebooks = next;
    this.selectedNotebookId = notebook.id;
    this.selectedTag = '';
    this.query = '';
    this.ensureSelectedNote(true);
    this.schedulePersist();
    return notebook.id;
  }

  createNote(isTodo: boolean = false): Note {
    let notebookId = '';
    if (this.selectedNotebookId !== '') {
      notebookId = this.selectedNotebookId;
    } else {
      const current = this.selectedNote();
      if (current !== null) {
        notebookId = current.notebookId;
      }
    }
    if (notebookId === '' || this.notebookById(notebookId) === null) {
      notebookId = this.ensureDefaultNotebook().id;
    }
    const now = Date.now();
    const note: Note = {
      id: this.newId('note'),
      title: 'Untitled',
      body: '',
      notebookId: notebookId,
      tags: [],
      isTodo: isTodo,
      completed: false,
      isPinned: false,
      createdAt: now,
      updatedAt: now
    };
    const next: Note[] = [note];
    for (let i = 0; i < this.notes.length; i++) {
      next.push(this.notes[i]);
    }
    this.notes = next;
    this.query = '';
    this.selectedTag = '';
    this.selectedNoteId = note.id;
    this.schedulePersist();
    return note;
  }

  updateNoteTitle(noteId: string, title: string): void {
    const existing = this.noteById(noteId);
    if (existing === null || existing.title === title) {
      return;
    }
    const updated = cloneNote(existing);
    updated.title = title;
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.schedulePersist();
  }

  updateNoteBody(noteId: string, body: string): void {
    const existing = this.noteById(noteId);
    if (existing === null || existing.body === body) {
      return;
    }
    const updated = cloneNote(existing);
    updated.body = body;
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.schedulePersist();
  }

  toggleChecklist(noteId: string, lineIndex: number): void {
    const existing = this.noteById(noteId);
    if (existing === null) {
      return;
    }
    const nextBody = toggleChecklistAtLine(existing.body, lineIndex);
    if (nextBody === existing.body) {
      return;
    }
    const updated = cloneNote(existing);
    updated.body = nextBody;
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.schedulePersist();
  }

  toggleTodo(noteId: string): void {
    const existing = this.noteById(noteId);
    if (existing === null) {
      return;
    }
    const updated = cloneNote(existing);
    updated.isTodo = !existing.isTodo;
    if (!updated.isTodo) {
      updated.completed = false;
    }
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  setTodoCompleted(noteId: string, completed: boolean): void {
    const existing = this.noteById(noteId);
    if (existing === null || !existing.isTodo) {
      return;
    }
    const updated = cloneNote(existing);
    updated.completed = completed;
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  togglePinned(noteId: string): void {
    const existing = this.noteById(noteId);
    if (existing === null) {
      return;
    }
    const updated = cloneNote(existing);
    updated.isPinned = !existing.isPinned;
    this.replaceNote(updated);
    this.schedulePersist();
  }

  addTag(noteId: string, rawTag: string): boolean {
    const tag = rawTag.trim();
    if (tag.length === 0) {
      return false;
    }
    const existing = this.noteById(noteId);
    if (existing === null) {
      return false;
    }
    if (this.hasTag(existing, tag)) {
      return false;
    }
    const updated = cloneNote(existing);
    updated.tags = updated.tags.slice();
    updated.tags.push(tag);
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.ensureSelectedNote(false);
    this.schedulePersist();
    return true;
  }

  removeTag(noteId: string, tag: string): void {
    const existing = this.noteById(noteId);
    if (existing === null) {
      return;
    }
    const nextTags: string[] = [];
    let removed = false;
    for (let i = 0; i < existing.tags.length; i++) {
      if (existing.tags[i].toLowerCase() === tag.toLowerCase()) {
        removed = true;
      } else {
        nextTags.push(existing.tags[i]);
      }
    }
    if (!removed) {
      return;
    }
    const updated = cloneNote(existing);
    updated.tags = nextTags;
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    if (this.selectedTag.toLowerCase() === tag.toLowerCase() && this.tagCount(tag) === 0) {
      this.selectedTag = '';
    }
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }

  moveNote(noteId: string, notebookId: string): boolean {
    const existing = this.noteById(noteId);
    if (existing === null || this.notebookById(notebookId) === null) {
      return false;
    }
    const updated = cloneNote(existing);
    updated.notebookId = notebookId;
    updated.updatedAt = Date.now();
    this.replaceNote(updated);
    this.ensureSelectedNote(true);
    this.schedulePersist();
    return true;
  }

  deleteNote(noteId: string): void {
    const existing = this.noteById(noteId);
    if (existing === null) {
      return;
    }
    const wasSelected = this.selectedNoteId === noteId;
    const next: Note[] = [];
    for (let i = 0; i < this.notes.length; i++) {
      if (this.notes[i].id !== noteId) {
        next.push(this.notes[i]);
      }
    }
    this.notes = next;
    if (wasSelected) {
      this.selectedNoteId = '';
      this.ensureSelectedNote(true);
    } else {
      this.ensureSelectedNote(false);
    }
    this.schedulePersist();
  }

  resetDemo(): void {
    this.seedDefaults();
    this.query = '';
    this.ensureSelectedNote(true);
    this.schedulePersist();
  }
}

export const appStore: AppStore = new AppStore();
