import { AppIcon } from './AppIcon';
import { AppColors } from '../core/Theme';

/**
 * Icon button that opens an ArkUI menu. Using a built-in Button as the anchor
 * keeps `bindMenu` on a native component while still drawing our own SVG icon.
 */
@ComponentV2
export struct AppMenuButton {
  @Param icon: string = 'more_horiz';
  @Param buttonSize: number = 30;
  @Param iconSize: number = 18;
  @Param color: string = AppColors.textSecondary;
  @Param bgColor: string = AppColors.transparent;
  @Param hoverBg: string = AppColors.hoverNeutral;
  @Param radius: number = 6;
  @Param label: string = '';
  @Param items: MenuElement[] = [];
  @Local hovered: boolean = false;

  build() {
    Button() {
      AppIcon({ name: this.icon, iconSize: this.iconSize, color: this.color })
    }
    .type(ButtonType.Normal)
    .stateEffect(true)
    .width(this.buttonSize)
    .height(this.buttonSize)
    .padding(0)
    .backgroundColor(this.hovered ? this.hoverBg : this.bgColor)
    .borderRadius(this.radius)
    .bindMenu(this.items)
    .onHover((isHover: boolean) => {
      this.hovered = isHover;
    })
    .accessibilityText(this.label.length > 0 ? this.label : this.icon)
  }
}
