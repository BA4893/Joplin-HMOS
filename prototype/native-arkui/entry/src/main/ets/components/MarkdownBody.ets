import {
  BlockKind,
  ChecklistItem,
  ImageRef,
  InlineKind,
  InlineSegment,
  ListItem,
  MdBlock,
  TableData,
  parseInline,
  parseMarkdown
} from '../core/MarkdownParser';
import { AppColors } from '../core/Theme';
import { appStore } from '../store/AppStore';
import { uiStore } from '../store/UiStore';
import { AppIcon } from './AppIcon';
import { CheckMark } from './CheckMark';

/**
 * Text with inline Markdown spans. The Text/ForEach/Span combination is
 * supported by ArkUI; ForEach keys include the segment content so a changed
 * paragraph never keeps stale spans.
 */
@ComponentV2
struct InlineText {
  @Param segments: InlineSegment[] = [];
  @Param baseSize: number = 15;
  @Param baseColor: string = AppColors.textPrimary;
  @Param baseLineHeight: number = 25;
  @Param bold: boolean = false;
  @Param italic: boolean = false;
  @Param strike: boolean = false;

  private weight(segment: InlineSegment): FontWeight {
    if (segment.kind === InlineKind.BOLD) {
      return FontWeight.Bold;
    }
    return this.bold ? FontWeight.Bold : FontWeight.Normal;
  }

  private style(segment: InlineSegment): FontStyle {
    if (segment.kind === InlineKind.ITALIC) {
      return FontStyle.Italic;
    }
    return this.italic ? FontStyle.Italic : FontStyle.Normal;
  }

  private foreground(segment: InlineSegment): string {
    if (segment.kind === InlineKind.LINK) {
      return AppColors.link;
    }
    if (segment.kind === InlineKind.CODE) {
      return '#9A4A1F';
    }
    return this.baseColor;
  }

  private decoration(segment: InlineSegment): TextDecorationType {
    if (segment.kind === InlineKind.LINK) {
      return TextDecorationType.Underline;
    }
    if (segment.kind === InlineKind.STRIKE) {
      return TextDecorationType.LineThrough;
    }
    return TextDecorationType.None;
  }

  private decorationColor(segment: InlineSegment): string {
    if (segment.kind === InlineKind.LINK) {
      return AppColors.link;
    }
    return this.baseColor;
  }

  private segmentKey(segment: InlineSegment, index: number): string {
    return index.toString() + ':' + segment.kind + ':' + segment.text + ':' + segment.url;
  }

  build() {
    Text() {
      ForEach(this.segments, (segment: InlineSegment, index: number) => {
        Span(segment.text)
          .fontWeight(this.weight(segment))
          .fontStyle(this.style(segment))
          .fontColor(this.foreground(segment))
          .decoration({ type: this.decoration(segment), color: this.decorationColor(segment) })
          .onClick(() => {
            if (segment.kind === InlineKind.LINK) {
              uiStore.openLink(segment.url);
            }
          })
      }, (segment: InlineSegment, index: number) => this.segmentKey(segment, index))
    }
    .width('100%')
    .fontSize(this.baseSize)
    .fontColor(this.baseColor)
    .fontWeight(this.bold ? FontWeight.Bold : FontWeight.Normal)
    .fontStyle(this.italic ? FontStyle.Italic : FontStyle.Normal)
    .lineHeight(this.baseLineHeight)
    .decoration({
      type: this.strike ? TextDecorationType.LineThrough : TextDecorationType.None,
      color: this.baseColor
    })
  }
}

/**
 * One image from the bundled poster set. Unknown image sources are shown as a
 * labelled placeholder instead of triggering a network request.
 */
@ComponentV2
struct MarkdownImageTile {
  @Param src: string = '';
  @Param alt: string = '';
  @Param tileWidth: number = 320;

  private isPiano(): boolean {
    return this.src === 'piano.png' || this.src === 'piano' || this.src === 'asset:piano';
  }

  private isVinyl(): boolean {
    return this.src === 'vinyl.png' || this.src === 'vinyl' || this.src === 'asset:vinyl';
  }

  build() {
    if (this.isPiano()) {
      Image($rawfile('media/piano.png'))
        .width(this.tileWidth)
        .aspectRatio(1.52)
        .objectFit(ImageFit.Cover)
        .borderRadius(3)
        .accessibilityText(this.alt.length > 0 ? this.alt : 'Vintage piano')
    } else if (this.isVinyl()) {
      Image($rawfile('media/vinyl.png'))
        .width(this.tileWidth)
        .aspectRatio(1.52)
        .objectFit(ImageFit.Cover)
        .borderRadius(3)
        .accessibilityText(this.alt.length > 0 ? this.alt : 'Vinyl record')
    } else {
      Column() {
        AppIcon({ name: 'image', iconSize: 24, color: AppColors.textMuted })
        Text(this.alt.length > 0 ? this.alt : 'Image not available')
          .fontSize(12.5)
          .fontColor(AppColors.textSecondary)
          .margin({ top: 8 })
          .textAlign(TextAlign.Center)
        Text(this.src)
          .fontSize(11)
          .fontColor(AppColors.textMuted)
          .margin({ top: 3 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width(this.tileWidth)
      .height(this.tileWidth / 1.52)
      .padding({ left: 12, right: 12 })
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#F1F3F6')
      .borderRadius(3)
      .border({ width: 1, color: AppColors.lineStrong, style: BorderStyle.Dashed })
    }
  }
}

@ComponentV2
struct MarkdownImagesView {
  @Param images: ImageRef[] = [];
  @Param contentWidth: number = 500;

  private twoUp(): boolean {
    return this.images.length === 2 && this.contentWidth >= 440;
  }

  private gridWidth(): number {
    return Math.min(this.contentWidth, 1100);
  }

  private halfWidth(): number {
    return (this.gridWidth() - 8) / 2;
  }

  private singleWidth(): number {
    return Math.min(this.contentWidth, 840);
  }

  build() {
    Column() {
      if (this.twoUp()) {
        Row({ space: 8 }) {
          MarkdownImageTile({
            src: this.images[0].src,
            alt: this.images[0].alt,
            tileWidth: this.halfWidth()
          })
          MarkdownImageTile({
            src: this.images[1].src,
            alt: this.images[1].alt,
            tileWidth: this.halfWidth()
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
      } else if (this.images.length === 2) {
        Column({ space: 8 }) {
          MarkdownImageTile({
            src: this.images[0].src,
            alt: this.images[0].alt,
            tileWidth: this.singleWidth()
          })
          MarkdownImageTile({
            src: this.images[1].src,
            alt: this.images[1].alt,
            tileWidth: this.singleWidth()
          })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      } else {
        Column({ space: 8 }) {
          ForEach(this.images, (image: ImageRef, index: number) => {
            MarkdownImageTile({
              src: image.src,
              alt: image.alt,
              tileWidth: this.singleWidth()
            })
          }, (image: ImageRef, index: number) => index.toString() + ':' + image.src)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ top: 10, bottom: 12 })
  }
}

@ComponentV2
struct MarkdownTableView {
  @Param table: TableData = { headers: [], rows: [] };
  @Param contentWidth: number = 500;

  private cellFont(): number {
    return this.contentWidth < 520 ? 12.5 : 14;
  }

  private cellLineHeight(): number {
    return this.contentWidth < 520 ? 18 : 21;
  }

  private cellPadding(): number {
    return this.contentWidth < 520 ? 7 : 10;
  }

  private columnWeight(index: number): number {
    const count = this.table.headers.length;
    if (count === 3) {
      if (index === 0) {
        return 1;
      }
      if (index === 1) {
        return 2.1;
      }
      return 1.18;
    }
    if (count === 2) {
      return index === 0 ? 1 : 1.7;
    }
    if (count > 3) {
      return index === 0 ? 1.25 : 1;
    }
    return 1;
  }

  @Builder
  tableRow(cells: string[], header: boolean, rowKey: string) {
    Flex({ direction: FlexDirection.Row, alignItems: ItemAlign.Stretch }) {
      ForEach(cells, (cell: string, index: number) => {
        Column() {
          InlineText({
            segments: parseInline(cell.length > 0 ? cell : ' '),
            baseSize: this.cellFont(),
            baseLineHeight: this.cellLineHeight(),
            baseColor: AppColors.textPrimary,
            bold: header
          })
        }
        .flexGrow(this.columnWeight(index))
        .flexBasis(0)
        .alignItems(HorizontalAlign.Start)
        .padding({
          left: this.cellPadding(),
          right: this.cellPadding(),
          top: 8,
          bottom: 8
        })
        .backgroundColor(header ? AppColors.tableHead : AppColors.white)
        .border({ width: 0.6, color: AppColors.tableBorder, style: BorderStyle.Dashed })
      }, (cell: string, index: number) => rowKey + ':' + index.toString() + ':' + cell)
    }
    .width('100%')
  }

  build() {
    Column() {
      this.tableRow(this.table.headers, true, 'h')
      ForEach(this.table.rows, (row: string[], rowIndex: number) => {
        this.tableRow(row, false, 'r' + rowIndex.toString())
      }, (row: string[], rowIndex: number) => 'row:' + rowIndex.toString() + ':' + row.join('|'))
    }
    .width('100%')
    .backgroundColor(AppColors.white)
    .margin({ top: 8, bottom: 12 })
  }
}

/**
 * Renders one parsed Markdown block. Each block owns its spacing so the parser
 * remains a pure text-to-structure pass.
 */
@ComponentV2
struct MarkdownBlockView {
  @Param block: MdBlock = {
    kind: BlockKind.PARAGRAPH,
    text: '',
    level: 0,
    lineIndex: 0,
    checks: [],
    listItems: [],
    table: { headers: [], rows: [] },
    images: []
  };
  @Param noteId: string = '';
  @Param contentWidth: number = 500;

  private narrow(): boolean {
    return this.contentWidth < 480;
  }

  private bodyFont(): number {
    return this.narrow() ? 14 : 15;
  }

  private bodyLine(): number {
    return this.narrow() ? 24 : 25;
  }

  private headingFont(level: number): number {
    if (level <= 1) {
      return this.narrow() ? 21 : 26;
    }
    if (level === 2) {
      return this.narrow() ? 18 : 20;
    }
    if (level === 3) {
      return this.narrow() ? 16 : 17;
    }
    return this.narrow() ? 15 : 15.5;
  }

  private headingLine(level: number): number {
    return this.headingFont(level) * 1.32;
  }

  @Builder
  checkItem(item: ChecklistItem) {
    Row() {
      CheckMark({
        checked: item.checked,
        visualSize: 16,
        hitPadding: 5,
        onTap: () => {
          appStore.toggleChecklist(this.noteId, item.lineIndex);
        }
      })
      Row() {
        InlineText({
          segments: parseInline(item.text),
          baseSize: this.bodyFont(),
          baseLineHeight: this.bodyLine(),
          baseColor: item.checked ? AppColors.textMuted : AppColors.textPrimary,
          strike: item.checked
        })
      }
      .layoutWeight(1)
      .margin({ left: 2 })
    }
    .width('100%')
    .padding({ left: this.narrow() ? item.indent * 15 : item.indent * 20 })
    .alignItems(VerticalAlign.Top)
    .margin({ top: 0.5, bottom: 0.5 })
  }

  @Builder
  listRow(item: ListItem) {
    Row() {
      Text(item.marker)
        .width(22)
        .fontSize(this.bodyFont())
        .fontColor(AppColors.textSecondary)
        .lineHeight(this.bodyLine())
      Row() {
        InlineText({
          segments: parseInline(item.text),
          baseSize: this.bodyFont(),
          baseLineHeight: this.bodyLine(),
          baseColor: AppColors.textPrimary
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: this.narrow() ? item.indent * 15 : item.indent * 20 })
    .alignItems(VerticalAlign.Top)
    .margin({ top: 1.5, bottom: 1.5 })
  }

  build() {
    if (this.block.kind === BlockKind.HEADING) {
      Column() {
        InlineText({
          segments: parseInline(this.block.text),
          baseSize: this.headingFont(this.block.level),
          baseLineHeight: this.headingLine(this.block.level),
          baseColor: AppColors.textPrimary,
          bold: true
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ top: 12, bottom: 7 })
    } else if (this.block.kind === BlockKind.PARAGRAPH) {
      Column() {
        InlineText({
          segments: parseInline(this.block.text),
          baseSize: this.bodyFont(),
          baseLineHeight: this.bodyLine(),
          baseColor: AppColors.textPrimary
        })
      }
      .width('100%')
      .margin({ bottom: 10 })
    } else if (this.block.kind === BlockKind.CHECKLIST) {
      Column() {
        ForEach(this.block.checks, (item: ChecklistItem) => {
          this.checkItem(item)
        }, (item: ChecklistItem) => item.lineIndex.toString() + ':' + (item.checked ? '1' : '0') +
          ':' + item.indent.toString() + ':' + item.text)
      }
      .width('100%')
      .margin({ top: 3, bottom: 9 })
    } else if (this.block.kind === BlockKind.BULLET_LIST || this.block.kind === BlockKind.ORDERED_LIST) {
      Column() {
        ForEach(this.block.listItems, (item: ListItem, index: number) => {
          this.listRow(item)
        }, (item: ListItem, index: number) => index.toString() + ':' + item.marker + ':' +
          item.indent.toString() + ':' + item.text)
      }
      .width('100%')
      .margin({ top: 2, bottom: 10 })
    } else if (this.block.kind === BlockKind.TABLE) {
      MarkdownTableView({ table: this.block.table, contentWidth: this.contentWidth })
    } else if (this.block.kind === BlockKind.IMAGES) {
      MarkdownImagesView({ images: this.block.images, contentWidth: this.contentWidth })
    } else if (this.block.kind === BlockKind.QUOTE) {
      Column() {
        InlineText({
          segments: parseInline(this.block.text),
          baseSize: this.bodyFont(),
          baseLineHeight: this.bodyLine(),
          baseColor: AppColors.textSecondary,
          italic: true
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 13, top: 2, bottom: 2 })
      .border({ width: { left: 3 }, color: '#D3DBE4' })
      .margin({ top: 3, bottom: 10 })
    } else if (this.block.kind === BlockKind.CODE) {
      Column() {
        Text(this.block.text)
          .width('100%')
          .fontSize(this.narrow() ? 12.5 : 13)
          .fontFamily('monospace')
          .fontColor('#3D4854')
          .lineHeight(this.narrow() ? 19 : 20)
          .textAlign(TextAlign.Start)
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(AppColors.codeBg)
      .borderRadius(4)
      .margin({ top: 3, bottom: 10 })
    } else if (this.block.kind === BlockKind.DIVIDER) {
      Divider()
        .color(AppColors.line)
        .strokeWidth(1)
        .margin({ top: 9, bottom: 9 })
    }
  }
}

/**
 * Scrollable note body. The editor mounts this in preview mode; the Markdown
 * source mode replaces it with a TextArea.
 */
@ComponentV2
export struct NoteBodyView {
  @Param noteId: string = '';
  @Param markdown: string = '';
  @Param contentWidth: number = 500;
  @Param horizontalPadding: number = 16;

  @Builder
  emptyState() {
    Column() {
      AppIcon({ name: 'edit', iconSize: 22, color: AppColors.textMuted })
      Text('This note is empty')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textSecondary)
        .margin({ top: 10 })
      Text('Use the pencil button to start writing. Markdown is supported, including checklists, tables and images.')
        .fontSize(13)
        .lineHeight(20)
        .fontColor(AppColors.textMuted)
        .margin({ top: 5 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 22, bottom: 20 })
  }

  build() {
    Column() {
      if (this.markdown.trim().length === 0) {
        this.emptyState()
      } else {
        ForEach(parseMarkdown(this.markdown), (block: MdBlock) => {
          MarkdownBlockView({
            block: block,
            noteId: this.noteId,
            contentWidth: this.contentWidth
          })
        }, (block: MdBlock) => JSON.stringify(block))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({
      left: this.horizontalPadding,
      right: this.horizontalPadding,
      top: 4,
      bottom: 28
    })
  }
}
