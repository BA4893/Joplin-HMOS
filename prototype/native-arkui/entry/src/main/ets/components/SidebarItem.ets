import { AppColors, AppMetrics } from '../core/Theme';
import { AppIcon } from './AppIcon';

/**
 * One row in the dark notebook/tag rail. Joplin's desktop rail has icon-free
 * notebook and tag rows (the "All notes" shortcut is the exception), so icons
 * are optional and the text inset is explicit.
 */
@ComponentV2
export struct SidebarItem {
  @Param icon: string = '';
  @Param title: string = '';
  @Param countLabel: string = '';
  @Param selected: boolean = false;
  @Param mutedLabel: boolean = false;
  @Param hasChildren: boolean = false;
  @Param expanded: boolean = false;
  @Param indent: number = 0;
  @Param inset: number = 44;
  @Param iconSize: number = 18;
  @Param iconGap: number = 9;
  @Event onTap: () => void = () => {
  };
  @Event onToggleExpand: () => void = () => {
  };
  @Local hovered: boolean = false;

  private labelColor(): string {
    if (this.selected) {
      return AppColors.white;
    }
    if (this.mutedLabel) {
      return AppColors.sidebarMuted;
    }
    return '#D9DCE1';
  }

  build() {
    Row() {
      if (this.hasChildren) {
        Row() {
          AppIcon({
            name: this.expanded ? 'expand_more' : 'chevron_right',
            iconSize: 16,
            color: this.selected ? AppColors.white : AppColors.sidebarMuted
          })
        }
        .width(18)
        .height(32)
        .justifyContent(FlexAlign.Center)
        .margin({ right: 2 })
        .onClick(() => {
          this.onToggleExpand();
        })
        .accessibilityText(this.expanded ? 'Collapse notebook' : 'Expand notebook')
      }

      if (this.icon.length > 0) {
        Row() {
          AppIcon({
            name: this.icon,
            iconSize: this.iconSize,
            color: this.selected ? AppColors.white :
              (this.mutedLabel ? AppColors.sidebarMuted : AppColors.sidebarIcon)
          })
        }
        .margin({ right: this.iconGap })
      }

      Text(this.title)
        .fontSize(15)
        .fontColor(this.labelColor())
        .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Normal)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)

      if (this.countLabel.length > 0) {
        Text(this.countLabel)
          .fontSize(14.5)
          .fontColor(this.selected ? '#C7CBD2' : AppColors.sidebarCount)
          .margin({ left: 8 })
      }
    }
    .width('100%')
    .height(AppMetrics.sidebarRowHeight)
    .padding({
      left: (this.hasChildren ? 22 :
        (this.icon.length > 0 ? Math.max(0, this.inset - this.iconSize - this.iconGap) : this.inset)) +
        this.indent * 16,
      right: 18
    })
    .backgroundColor(this.selected ? AppColors.sidebarSelected :
      (this.hovered ? AppColors.sidebarHover : AppColors.transparent))
    .onClick(() => {
      this.onTap();
    })
    .onHover((isHover: boolean) => {
      this.hovered = isHover;
    })
    .accessibilityText(this.title)
  }
}
