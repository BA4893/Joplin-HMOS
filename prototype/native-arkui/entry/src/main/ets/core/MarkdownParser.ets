/**
 * A deliberately small, dependency-free Markdown parser for the subset the
 * editor renders: headings, paragraphs, task lists, bullet and numbered lists,
 * pipe tables, images, quotes, fenced code and dividers.
 *
 * It keeps the source line index on list items so the renderer can write a
 * checkbox toggle straight back into the Markdown body.
 */

export enum BlockKind {
  HEADING = 'heading',
  PARAGRAPH = 'paragraph',
  CHECKLIST = 'checklist',
  BULLET_LIST = 'bullet',
  ORDERED_LIST = 'ordered',
  TABLE = 'table',
  IMAGES = 'images',
  QUOTE = 'quote',
  CODE = 'code',
  DIVIDER = 'divider'
}

export enum InlineKind {
  TEXT = 'text',
  BOLD = 'bold',
  ITALIC = 'italic',
  STRIKE = 'strike',
  CODE = 'code',
  LINK = 'link'
}

export interface InlineSegment {
  kind: InlineKind;
  text: string;
  url: string;
}

export interface ChecklistItem {
  lineIndex: number;
  indent: number;
  checked: boolean;
  text: string;
}

export interface ListItem {
  indent: number;
  marker: string;
  text: string;
}

export interface TableData {
  headers: string[];
  rows: string[][];
}

export interface ImageRef {
  alt: string;
  src: string;
}

export interface MdBlock {
  kind: BlockKind;
  text: string;
  level: number;
  lineIndex: number;
  checks: ChecklistItem[];
  listItems: ListItem[];
  table: TableData;
  images: ImageRef[];
}

export function splitMarkdownLines(body: string): string[] {
  const normalized = body.split('\r\n').join('\n').split('\r').join('\n');
  return normalized.split('\n');
}

function makeBlock(kind: BlockKind, lineIndex: number): MdBlock {
  return {
    kind: kind,
    text: '',
    level: 0,
    lineIndex: lineIndex,
    checks: [],
    listItems: [],
    table: { headers: [], rows: [] },
    images: []
  };
}

function countLeadingWhitespace(line: string): number {
  let i = 0;
  while (i < line.length) {
    const ch = line.charAt(i);
    if (ch !== ' ' && ch !== '\t') {
      break;
    }
    i++;
  }
  return i;
}

function indentLevel(line: string): number {
  let width = 0;
  let i = 0;
  while (i < line.length) {
    const ch = line.charAt(i);
    if (ch === ' ') {
      width++;
    } else if (ch === '\t') {
      width += 2;
    } else {
      break;
    }
    i++;
  }
  return Math.floor(width / 2);
}

function headingLevel(line: string): number {
  const trimmed = line.trimStart();
  let count = 0;
  while (count < 6 && count < trimmed.length && trimmed.charAt(count) === '#') {
    count++;
  }
  if (count > 0 && count < trimmed.length && trimmed.charAt(count) === ' ') {
    return count;
  }
  return 0;
}

function parseChecklistLine(line: string, lineIndex: number): ChecklistItem | null {
  const trimmed = line.trimStart();
  if (trimmed.length < 6) {
    return null;
  }
  const bullet = trimmed.charAt(0);
  if (bullet !== '-' && bullet !== '*' && bullet !== '+') {
    return null;
  }
  if (trimmed.charAt(1) !== ' ' || trimmed.charAt(2) !== '[') {
    return null;
  }
  const mark = trimmed.charAt(3);
  if (mark !== ' ' && mark !== 'x' && mark !== 'X') {
    return null;
  }
  if (trimmed.charAt(4) !== ']' || trimmed.charAt(5) !== ' ') {
    return null;
  }
  return {
    lineIndex: lineIndex,
    indent: indentLevel(line),
    checked: mark !== ' ',
    text: trimmed.substring(6)
  };
}

function parseBulletLine(line: string): ListItem | null {
  const trimmed = line.trimStart();
  if (trimmed.length < 3) {
    return null;
  }
  const bullet = trimmed.charAt(0);
  if (bullet !== '-' && bullet !== '*' && bullet !== '+') {
    return null;
  }
  if (trimmed.charAt(1) !== ' ') {
    return null;
  }
  if (trimmed.charAt(2) === '[') {
    return null;
  }
  return {
    indent: indentLevel(line),
    marker: '•',
    text: trimmed.substring(2)
  };
}

function parseOrderedLine(line: string): ListItem | null {
  const trimmed = line.trimStart();
  let i = 0;
  while (i < trimmed.length && trimmed.charAt(i) >= '0' && trimmed.charAt(i) <= '9') {
    i++;
  }
  if (i === 0 || i + 1 >= trimmed.length || trimmed.charAt(i) !== '.' || trimmed.charAt(i + 1) !== ' ') {
    return null;
  }
  return {
    indent: indentLevel(line),
    marker: trimmed.substring(0, i + 1),
    text: trimmed.substring(i + 2)
  };
}

function parseImageLine(line: string): ImageRef | null {
  const trimmed = line.trim();
  if (!trimmed.startsWith('![')) {
    return null;
  }
  const middle = trimmed.indexOf('](');
  if (middle < 0 || !trimmed.endsWith(')')) {
    return null;
  }
  const afterAlt = trimmed.substring(middle + 2, trimmed.length - 1);
  if (afterAlt.indexOf(')') >= 0 || afterAlt.length === 0) {
    return null;
  }
  return {
    alt: trimmed.substring(2, middle),
    src: afterAlt
  };
}

function isDivider(line: string): boolean {
  const trimmed = line.trim();
  if (trimmed.length < 3) {
    return false;
  }
  const mark = trimmed.charAt(0);
  if (mark !== '-' && mark !== '*' && mark !== '_') {
    return false;
  }
  if (trimmed.split(mark).join('').length !== 0) {
    return false;
  }
  return trimmed.length >= 3;
}

function splitTableRow(line: string): string[] {
  let trimmed = line.trim();
  if (trimmed.startsWith('|')) {
    trimmed = trimmed.substring(1);
  }
  if (trimmed.endsWith('|')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  const parts = trimmed.split('|');
  const cells: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    cells.push(parts[i].trim());
  }
  return cells;
}

function isSeparatorCells(cells: string[]): boolean {
  if (cells.length === 0) {
    return false;
  }
  for (let i = 0; i < cells.length; i++) {
    const cell = cells[i].trim();
    if (cell.length < 1) {
      return false;
    }
    let dashCount = 0;
    for (let j = 0; j < cell.length; j++) {
      const ch = cell.charAt(j);
      if (ch === '-') {
        dashCount++;
      } else if (ch !== ':') {
        return false;
      }
    }
    if (dashCount === 0) {
      return false;
    }
  }
  return true;
}

function isTableStart(lines: string[], index: number): boolean {
  if (index + 1 >= lines.length) {
    return false;
  }
  const head = lines[index];
  const sep = lines[index + 1];
  if (head.indexOf('|') < 0 || sep.indexOf('|') < 0) {
    return false;
  }
  const headCells = splitTableRow(head);
  const sepCells = splitTableRow(sep);
  if (headCells.length === 0 || headCells.length !== sepCells.length) {
    return false;
  }
  return isSeparatorCells(sepCells);
}

function startsBlock(lines: string[], index: number): boolean {
  if (index < 0 || index >= lines.length) {
    return false;
  }
  const line = lines[index];
  if (line.trim().length === 0) {
    return false;
  }
  const trimmed = line.trimStart();
  if (trimmed.startsWith('```')) {
    return true;
  }
  if (headingLevel(line) > 0) {
    return true;
  }
  if (isTableStart(lines, index)) {
    return true;
  }
  if (isDivider(line)) {
    return true;
  }
  if (parseChecklistLine(line, index) !== null) {
    return true;
  }
  if (parseBulletLine(line) !== null) {
    return true;
  }
  if (parseOrderedLine(line) !== null) {
    return true;
  }
  if (parseImageLine(line) !== null) {
    return true;
  }
  if (trimmed.startsWith('>')) {
    return true;
  }
  return false;
}

function normalizeRow(cells: string[], count: number): string[] {
  const result: string[] = [];
  for (let i = 0; i < count; i++) {
    result.push(i < cells.length ? cells[i] : '');
  }
  return result;
}

export function parseMarkdown(body: string): MdBlock[] {
  const blocks: MdBlock[] = [];
  const lines = splitMarkdownLines(body);
  let i = 0;

  while (i < lines.length) {
    const line = lines[i];
    if (line.trim().length === 0) {
      i++;
      continue;
    }

    const trimmed = line.trimStart();

    if (trimmed.startsWith('```')) {
      const block = makeBlock(BlockKind.CODE, i);
      i++;
      const codeLines: string[] = [];
      while (i < lines.length && !lines[i].trimStart().startsWith('```')) {
        codeLines.push(lines[i]);
        i++;
      }
      if (i < lines.length) {
        i++;
      }
      block.text = codeLines.join('\n');
      blocks.push(block);
      continue;
    }

    const heading = headingLevel(line);
    if (heading > 0) {
      const block = makeBlock(BlockKind.HEADING, i);
      block.level = heading;
      block.text = trimmed.substring(heading).trim();
      blocks.push(block);
      i++;
      continue;
    }

    if (isTableStart(lines, i)) {
      const block = makeBlock(BlockKind.TABLE, i);
      block.table.headers = splitTableRow(lines[i]);
      const columnCount = block.table.headers.length;
      i += 2;
      while (i < lines.length && lines[i].trim().length > 0 && lines[i].indexOf('|') >= 0) {
        const candidate = lines[i].trim();
        if (candidate.startsWith('#')) {
          break;
        }
        block.table.rows.push(normalizeRow(splitTableRow(lines[i]), columnCount));
        i++;
      }
      blocks.push(block);
      continue;
    }

    if (isDivider(line)) {
      blocks.push(makeBlock(BlockKind.DIVIDER, i));
      i++;
      continue;
    }

    if (parseChecklistLine(line, i) !== null) {
      const block = makeBlock(BlockKind.CHECKLIST, i);
      while (i < lines.length) {
        const item = parseChecklistLine(lines[i], i);
        if (item === null) {
          break;
        }
        block.checks.push(item);
        i++;
      }
      blocks.push(block);
      continue;
    }

    if (parseBulletLine(line) !== null) {
      const block = makeBlock(BlockKind.BULLET_LIST, i);
      while (i < lines.length) {
        const item = parseBulletLine(lines[i]);
        if (item === null) {
          break;
        }
        block.listItems.push(item);
        i++;
      }
      blocks.push(block);
      continue;
    }

    if (parseOrderedLine(line) !== null) {
      const block = makeBlock(BlockKind.ORDERED_LIST, i);
      while (i < lines.length) {
        const item = parseOrderedLine(lines[i]);
        if (item === null) {
          break;
        }
        block.listItems.push(item);
        i++;
      }
      blocks.push(block);
      continue;
    }

    if (parseImageLine(line) !== null) {
      const block = makeBlock(BlockKind.IMAGES, i);
      while (i < lines.length) {
        const image = parseImageLine(lines[i]);
        if (image === null) {
          break;
        }
        block.images.push(image);
        i++;
      }
      blocks.push(block);
      continue;
    }

    if (trimmed.startsWith('>')) {
      const block = makeBlock(BlockKind.QUOTE, i);
      const quoteLines: string[] = [];
      while (i < lines.length) {
        const quote = lines[i].trimStart();
        if (!quote.startsWith('>')) {
          break;
        }
        let content = quote.substring(1);
        if (content.startsWith(' ')) {
          content = content.substring(1);
        }
        quoteLines.push(content);
        i++;
      }
      block.text = quoteLines.join('\n');
      blocks.push(block);
      continue;
    }

    const block = makeBlock(BlockKind.PARAGRAPH, i);
    const paragraphLines: string[] = [];
    let j = i;
    while (j < lines.length) {
      if (lines[j].trim().length === 0) {
        break;
      }
      if (j > i && startsBlock(lines, j)) {
        break;
      }
      paragraphLines.push(lines[j]);
      j++;
    }
    if (j === i) {
      j++;
      paragraphLines.push(line);
    }
    block.text = paragraphLines.join('\n');
    i = j;
    blocks.push(block);
  }

  return blocks;
}

function pushInline(segments: InlineSegment[], kind: InlineKind, text: string, url: string): void {
  if (text.length === 0) {
    return;
  }
  segments.push({ kind: kind, text: text, url: url });
}

export function parseInline(text: string): InlineSegment[] {
  const segments: InlineSegment[] = [];
  let buffer = '';
  let i = 0;

  while (i < text.length) {
    const ch = text.charAt(i);

    if (ch === 'h' && (text.startsWith('http://', i) || text.startsWith('https://', i))) {
      let end = i;
      while (end < text.length) {
        const current = text.charAt(end);
        if (current === ' ' || current === '\n' || current === '\t' || current === ')') {
          break;
        }
        end++;
      }
      let url = text.substring(i, end);
      while (url.endsWith('.') || url.endsWith(',') || url.endsWith(';') || url.endsWith(':')) {
        url = url.substring(0, url.length - 1);
      }
      if (url.length > 8) {
        pushInline(segments, InlineKind.TEXT, buffer, '');
        buffer = '';
        pushInline(segments, InlineKind.LINK, url, url);
        i += url.length;
        continue;
      }
    }

    if (ch === '[') {
      const closeLabel = text.indexOf('](', i + 1);
      if (closeLabel > 0) {
        const closeUrl = text.indexOf(')', closeLabel + 2);
        if (closeUrl > closeLabel + 2) {
          pushInline(segments, InlineKind.TEXT, buffer, '');
          buffer = '';
          pushInline(
            segments,
            InlineKind.LINK,
            text.substring(i + 1, closeLabel),
            text.substring(closeLabel + 2, closeUrl)
          );
          i = closeUrl + 1;
          continue;
        }
      }
    }

    if (ch === '`') {
      const end = text.indexOf('`', i + 1);
      if (end > i + 1) {
        pushInline(segments, InlineKind.TEXT, buffer, '');
        buffer = '';
        pushInline(segments, InlineKind.CODE, text.substring(i + 1, end), '');
        i = end + 1;
        continue;
      }
    }

    if (ch === '*') {
      let doubleFound = false;
      if (text.charAt(i + 1) === '*') {
        const end = text.indexOf('**', i + 2);
        if (end > i + 2) {
          pushInline(segments, InlineKind.TEXT, buffer, '');
          buffer = '';
          pushInline(segments, InlineKind.BOLD, text.substring(i + 2, end), '');
          i = end + 2;
          doubleFound = true;
        }
      }
      if (!doubleFound) {
        const end = text.indexOf('*', i + 1);
        if (end > i + 1) {
          pushInline(segments, InlineKind.TEXT, buffer, '');
          buffer = '';
          pushInline(segments, InlineKind.ITALIC, text.substring(i + 1, end), '');
          i = end + 1;
          continue;
        }
      }
      if (doubleFound) {
        continue;
      }
    }

    if (ch === '~' && text.charAt(i + 1) === '~') {
      const end = text.indexOf('~~', i + 2);
      if (end > i + 2) {
        pushInline(segments, InlineKind.TEXT, buffer, '');
        buffer = '';
        pushInline(segments, InlineKind.STRIKE, text.substring(i + 2, end), '');
        i = end + 2;
        continue;
      }
    }

    buffer += ch;
    i++;
  }

  pushInline(segments, InlineKind.TEXT, buffer, '');
  if (segments.length === 0) {
    segments.push({ kind: InlineKind.TEXT, text: '', url: '' });
  }
  return segments;
}

/**
 * Flips the checkbox marker on the given source line. Returns the original
 * body when the line is no longer a task-list line.
 */
export function toggleChecklistAtLine(body: string, lineIndex: number): string {
  const lines = splitMarkdownLines(body);
  if (lineIndex < 0 || lineIndex >= lines.length) {
    return body;
  }
  const item = parseChecklistLine(lines[lineIndex], lineIndex);
  if (item === null) {
    return body;
  }
  const line = lines[lineIndex];
  const trimmed = line.trimStart();
  const markPosition = line.indexOf('[', line.length - trimmed.length);
  if (markPosition < 0 || markPosition + 2 >= line.length) {
    return body;
  }
  const mark = item.checked ? ' ' : 'x';
  lines[lineIndex] = line.substring(0, markPosition + 1) + mark + line.substring(markPosition + 2);
  return lines.join('\n');
}
