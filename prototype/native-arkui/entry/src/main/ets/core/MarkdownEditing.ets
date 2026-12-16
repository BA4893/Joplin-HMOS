/**
 * Pure Markdown editing commands used by the toolbar. Keeping them outside the
 * view makes the selection behaviour predictable and easy to test.
 */

export interface MarkdownEditResult {
  body: string;
  selectionStart: number;
  selectionEnd: number;
}

function clamp(value: number, min: number, max: number): number {
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}

function wrapped(
  body: string,
  start: number,
  end: number,
  prefix: string,
  suffix: string,
  placeholder: string
): MarkdownEditResult {
  const selected = body.substring(start, end);
  const content = selected.length > 0 ? selected : placeholder;
  const replacement = prefix + content + suffix;
  const next = body.substring(0, start) + replacement + body.substring(end);
  const selectionStart = start + prefix.length;
  return {
    body: next,
    selectionStart: selectionStart,
    selectionEnd: selectionStart + content.length
  };
}

function linePrefixCommand(body: string, start: number, end: number, marker: string): MarkdownEditResult {
  const lineStart = start > 0 ? body.lastIndexOf('\n', start - 1) + 1 : 0;
  let selectionEnd = end;
  if (selectionEnd > lineStart && body.charAt(selectionEnd - 1) === '\n') {
    selectionEnd--;
  }
  const nextBreak = body.indexOf('\n', selectionEnd);
  const lineEnd = nextBreak < 0 ? body.length : nextBreak;
  const block = body.substring(lineStart, lineEnd);
  const lines = block.split('\n');
  let counter = 0;
  const output: string[] = [];
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (line.trim().length === 0 && lines.length > 1) {
      output.push(line);
      continue;
    }
    const leading = line.length - line.trimStart().length;
    counter++;
    let actualMarker = marker;
    if (marker === 'numbered') {
      actualMarker = counter.toString() + '. ';
    }
    output.push(line.substring(0, leading) + actualMarker + line.substring(leading));
  }
  const replacement = output.join('\n');
  const next = body.substring(0, lineStart) + replacement + body.substring(lineEnd);
  const caret = lineStart + replacement.length;
  return { body: next, selectionStart: caret, selectionEnd: caret };
}

function insertTable(body: string, start: number, end: number): MarkdownEditResult {
  const template = '| Column 1 | Column 2 |\n| --- | --- |\n|  |  |';
  let prefix = '';
  let suffix = '';
  if (start > 0 && body.charAt(start - 1) !== '\n') {
    prefix = '\n\n';
  }
  if (end < body.length && body.charAt(end) !== '\n') {
    suffix = '\n\n';
  }
  const replacement = prefix + template + suffix;
  const next = body.substring(0, start) + replacement + body.substring(end);
  const labelStart = start + prefix.length + 2;
  return {
    body: next,
    selectionStart: labelStart,
    selectionEnd: labelStart + 'Column 1'.length
  };
}

/**
 * Applies one formatting command around the current selection (or inserts a
 * useful placeholder when nothing is selected).
 */
export function applyMarkdownCommand(
  body: string,
  selectionStart: number,
  selectionEnd: number,
  command: string
): MarkdownEditResult {
  const start = clamp(Math.min(selectionStart, selectionEnd), 0, body.length);
  const end = clamp(Math.max(selectionStart, selectionEnd), 0, body.length);

  if (command === 'bold') {
    return wrapped(body, start, end, '**', '**', 'bold text');
  }
  if (command === 'italic') {
    return wrapped(body, start, end, '*', '*', 'italic text');
  }
  if (command === 'strike') {
    return wrapped(body, start, end, '~~', '~~', 'strikethrough');
  }
  if (command === 'code') {
    return wrapped(body, start, end, '`', '`', 'code');
  }
  if (command === 'link') {
    return wrapped(body, start, end, '[', '](https://)', 'link text');
  }
  if (command === 'codeblock') {
    return wrapped(body, start, end, '```\n', '\n```', 'code');
  }
  if (command === 'bullet') {
    return linePrefixCommand(body, start, end, '- ');
  }
  if (command === 'numbered') {
    return linePrefixCommand(body, start, end, 'numbered');
  }
  if (command === 'checklist') {
    return linePrefixCommand(body, start, end, '- [ ] ');
  }
  if (command === 'heading') {
    return linePrefixCommand(body, start, end, '## ');
  }
  if (command === 'table') {
    return insertTable(body, start, end);
  }
  return { body: body, selectionStart: start, selectionEnd: end };
}

/**
 * Appends a command at the end of a body with a separating newline. Used when
 * the toolbar is pressed while the note is in the rendered (preview) mode.
 */
export function appendMarkdownCommand(body: string, command: string): MarkdownEditResult {
  let base = body;
  let insertionPoint = base.length;
  if (base.length > 0 && !base.endsWith('\n')) {
    base += '\n';
    insertionPoint = base.length;
  }
  return applyMarkdownCommand(base, insertionPoint, insertionPoint, command);
}
