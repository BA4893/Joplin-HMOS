import { AppIcon } from './AppIcon';
import { AppColors } from '../core/Theme';

/**
 * Compact checkbox shared by the note list and task-list rendering. The outer
 * hit area is larger than the glyph on touch devices, and clicks stop here so
 * they do not also select the surrounding note row.
 */
@ComponentV2
export struct CheckMark {
  @Param checked: boolean = false;
  @Param visualSize: number = 16;
  @Param hitPadding: number = 4;
  @Param tickColor: string = AppColors.accent;
  @Param outlineTint: string = AppColors.checkboxBorder;
  @Param disabled: boolean = false;
  @Event onTap: () => void = () => {
  };

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.checked) {
          AppIcon({ name: 'check', iconSize: this.visualSize * 0.72, color: AppColors.white })
        }
      }
      .width(this.visualSize)
      .height(this.visualSize)
      .backgroundColor(this.checked ? this.tickColor : AppColors.white)
      .border({
        width: 1.4,
        color: this.checked ? this.tickColor : this.outlineTint
      })
      .borderRadius(3.2)
    }
    .width(this.visualSize + this.hitPadding * 2)
    .height(this.visualSize + this.hitPadding * 2)
    .opacity(this.disabled ? 0.5 : 1)
    .onClick(() => {
      if (!this.disabled) {
        this.onTap();
      }
    })
    .accessibilityText(this.checked ? 'Completed' : 'Not completed')
  }
}
