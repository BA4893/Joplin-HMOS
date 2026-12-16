import { Note, SortMode } from '../model/Models';
import { appStore } from '../store/AppStore';
import { DialogType, uiStore } from '../store/UiStore';

/**
 * Shared menu model for the editor "more" button and the mobile kebab. Keeping
 * this in one place guarantees both entry points offer identical operations.
 */
export function noteMenuItems(note: Note): MenuElement[] {
  const items: MenuElement[] = [];
  items.push({
    value: note.isPinned ? 'Unpin note' : 'Pin note',
    action: () => {
      appStore.togglePinned(note.id);
    }
  });
  items.push({
    value: note.isTodo ? 'Convert to note' : 'Convert to to-do',
    action: () => {
      appStore.toggleTodo(note.id);
    }
  });
  items.push({
    value: 'Edit tags...',
    action: () => {
      uiStore.openDialog(DialogType.TAGS, note.id);
    }
  });
  items.push({
    value: 'Move to notebook...',
    action: () => {
      uiStore.openDialog(DialogType.MOVE_NOTE, note.id);
    }
  });
  items.push({
    value: 'Note info',
    action: () => {
      uiStore.openDialog(DialogType.NOTE_INFO, note.id);
    }
  });
  items.push({
    value: 'Delete note',
    action: () => {
      uiStore.openDialog(DialogType.DELETE_NOTE, note.id);
    }
  });
  return items;
}

/**
 * Sort and completed-filter menu shared by the desktop list header and the
 * phone list app bar.
 */
export function sortMenuItems(): MenuElement[] {
  const items: MenuElement[] = [];
  items.push({
    value: (appStore.sortMode === SortMode.UPDATED ? '✓ ' : '    ') + 'Updated',
    action: () => {
      appStore.setSortMode(SortMode.UPDATED);
    }
  });
  items.push({
    value: (appStore.sortMode === SortMode.TITLE ? '✓ ' : '    ') + 'Title',
    action: () => {
      appStore.setSortMode(SortMode.TITLE);
    }
  });
  items.push({
    value: (appStore.sortMode === SortMode.CREATED ? '✓ ' : '    ') + 'Created',
    action: () => {
      appStore.setSortMode(SortMode.CREATED);
    }
  });
  items.push({
    value: (appStore.hideCompleted ? '✓ ' : '    ') + 'Hide completed',
    action: () => {
      appStore.setHideCompleted(!appStore.hideCompleted);
    }
  });
  items.push({
    value: (appStore.sortReversed ? '✓ ' : '    ') + 'Reverse order',
    action: () => {
      appStore.toggleSortDirection();
    }
  });
  return items;
}
