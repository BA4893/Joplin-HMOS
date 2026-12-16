/**
 * Plain data contracts shared by persistence, the stores and the views.
 * Kept as interfaces so the persisted JSON can be validated and hydrated
 * without depending on runtime class metadata.
 */
export interface Notebook {
  id: string;
  title: string;
  parentId: string;
  createdAt: number;
  updatedAt: number;
}

export interface Note {
  id: string;
  title: string;
  body: string;
  notebookId: string;
  tags: string[];
  isTodo: boolean;
  completed: boolean;
  isPinned: boolean;
  createdAt: number;
  updatedAt: number;
}

export interface TagCount {
  name: string;
  count: number;
}

export enum SortMode {
  UPDATED = 'updated',
  TITLE = 'title',
  CREATED = 'created'
}

export function emptyNote(): Note {
  return {
    id: '',
    title: '',
    body: '',
    notebookId: '',
    tags: [],
    isTodo: false,
    completed: false,
    isPinned: false,
    createdAt: 0,
    updatedAt: 0
  };
}

export function cloneNote(note: Note): Note {
  return {
    id: note.id,
    title: note.title,
    body: note.body,
    notebookId: note.notebookId,
    tags: note.tags.slice(),
    isTodo: note.isTodo,
    completed: note.completed,
    isPinned: note.isPinned,
    createdAt: note.createdAt,
    updatedAt: note.updatedAt
  };
}

export function cloneNotebook(notebook: Notebook): Notebook {
  return {
    id: notebook.id,
    title: notebook.title,
    parentId: notebook.parentId,
    createdAt: notebook.createdAt,
    updatedAt: notebook.updatedAt
  };
}

export function sortModeLabel(mode: SortMode): string {
  if (mode === SortMode.TITLE) {
    return 'Title';
  }
  if (mode === SortMode.CREATED) {
    return 'Created';
  }
  return 'Updated';
}
