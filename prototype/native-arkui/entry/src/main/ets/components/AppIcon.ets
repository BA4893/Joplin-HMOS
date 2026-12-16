import { IconAssets } from './IconAssets';
import { AppColors } from '../core/Theme';

/**
 * Monochrome SVG icon. Material Symbols outline glyphs are stored as raw files
 * and tinted through Image.fillColor, which keeps the icon family lightweight.
 */
@ComponentV2
export struct AppIcon {
  @Param name: string = 'search';
  @Param iconSize: number = 18;
  @Param color: string = AppColors.textSecondary;

  build() {
    Image(IconAssets.byName(this.name))
      .width(this.iconSize)
      .height(this.iconSize)
      .objectFit(ImageFit.Contain)
      .fillColor(this.color)
  }
}
