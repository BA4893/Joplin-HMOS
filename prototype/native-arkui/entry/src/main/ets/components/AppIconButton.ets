import { AppIcon } from './AppIcon';
import { AppColors } from '../core/Theme';

/**
 * Square icon button with hover and active states. Used for both the dense
 * desktop toolbar and the touch-first mobile header.
 */
@ComponentV2
export struct AppIconButton {
  @Param icon: string = 'search';
  @Param buttonSize: number = 30;
  @Param iconSize: number = 18;
  @Param color: string = AppColors.textSecondary;
  @Param bgColor: string = AppColors.transparent;
  @Param hoverBg: string = AppColors.hoverNeutral;
  @Param active: boolean = false;
  @Param activeBg: string = AppColors.accentSoft;
  @Param activeColor: string = AppColors.accent;
  @Param radius: number = 6;
  @Param disabled: boolean = false;
  @Param label: string = '';
  @Event onTap: () => void = () => {
  };
  @Local hovered: boolean = false;

  build() {
    Stack({ alignContent: Alignment.Center }) {
      AppIcon({
        name: this.icon,
        iconSize: this.iconSize,
        color: this.disabled ? AppColors.disabled : (this.active ? this.activeColor : this.color)
      })
    }
    .width(this.buttonSize)
    .height(this.buttonSize)
    .backgroundColor(this.disabled ? AppColors.transparent :
      (this.active ? this.activeBg : (this.hovered ? this.hoverBg : this.bgColor)))
    .borderRadius(this.radius)
    .onClick(() => {
      if (!this.disabled) {
        this.onTap();
      }
    })
    .onHover((isHover: boolean) => {
      this.hovered = isHover;
    })
    .accessibilityText(this.label.length > 0 ? this.label : this.icon)
  }
}
