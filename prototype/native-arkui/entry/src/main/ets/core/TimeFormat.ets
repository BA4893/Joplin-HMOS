const MONTHS: string[] = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

function pad2(value: number): string {
  return value < 10 ? '0' + value.toString() : value.toString();
}

/** The compact timestamp shown in the desktop note header: 03/06/2021 16:49. */
export function formatNoteDate(timestamp: number): string {
  if (timestamp <= 0) {
    return '';
  }
  const date = new Date(timestamp);
  return pad2(date.getDate()) + '/' + pad2(date.getMonth() + 1) + '/' +
    date.getFullYear().toString() + ' ' + pad2(date.getHours()) + ':' + pad2(date.getMinutes());
}

/** A readable timestamp used by dialogs and the note info sheet. */
export function formatLongDate(timestamp: number): string {
  if (timestamp <= 0) {
    return 'Unknown';
  }
  const date = new Date(timestamp);
  return date.getDate().toString() + ' ' + MONTHS[date.getMonth()] + ' ' +
    date.getFullYear().toString() + ' at ' + pad2(date.getHours()) + ':' + pad2(date.getMinutes());
}

export function formatClock(timestamp: number): string {
  if (timestamp <= 0) {
    return '';
  }
  const date = new Date(timestamp);
  return pad2(date.getHours()) + ':' + pad2(date.getMinutes()) + ':' + pad2(date.getSeconds());
}
