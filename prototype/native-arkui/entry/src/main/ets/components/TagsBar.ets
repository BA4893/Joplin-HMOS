import { AppColors, AppMetrics } from '../core/Theme';
import { appStore } from '../store/AppStore';
import { uiStore } from '../store/UiStore';
import { AppIcon } from './AppIcon';

/**
 * Bottom tag strip of the note editor. It stays put while the note body
 * scrolls, mirroring Joplin's desktop editor footer.
 */
@ComponentV2
export struct TagsBar {
  @Param horizontalPadding: number = 16;

  private tags(): string[] {
    const note = appStore.selectedNote();
    return note === null ? [] : note.tags;
  }

  build() {
    Row() {
      AppIcon({ name: 'label', iconSize: 16, color: AppColors.textMuted })

      Row() {
        Scroll() {
          Row() {
            ForEach(this.tags(), (tag: string) => {
              Row() {
                Text(tag)
                  .fontSize(12)
                  .fontColor(AppColors.chipText)
                  .maxLines(1)
              }
              .height(24)
              .padding({ left: 10, right: 10 })
              .backgroundColor(AppColors.chipBg)
              .borderRadius(AppMetrics.radiusPill)
              .margin({ right: 7 })
            }, (tag: string) => tag)

            Text('Click to add tags...')
              .fontSize(12.5)
              .fontColor(AppColors.textMuted)
              .maxLines(1)
          }
          .height(AppMetrics.tagsBarHeight)
          .alignItems(VerticalAlign.Center)
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.None)
        .layoutWeight(1)
        .margin({ left: 10 })
        .height(AppMetrics.tagsBarHeight)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height(AppMetrics.tagsBarHeight)
    .padding({
      left: this.horizontalPadding,
      right: this.horizontalPadding
    })
    .backgroundColor(AppColors.white)
    .onClick(() => {
      uiStore.openTagsForSelected();
    })
  }
}
