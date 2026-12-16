import { appStore } from '../store/AppStore';
import { AppColors } from '../core/Theme';
import { AppIcon } from './AppIcon';

/**
 * Borderless search field wrapped in a compact rounded container. The clear
 * affordance only appears when there is text, and the magnifier uses the
 * accent colour at rest.
 */
@ComponentV2
export struct SearchBox {
  @Local focused: boolean = false;
  @Param fieldHeight: number = 32;

  private inputHeight(): number {
    return Math.max(26, this.fieldHeight - 4);
  }

  private inputFont(): number {
    return this.fieldHeight >= 38 ? 15 : 14;
  }

  private glyphSize(): number {
    return this.fieldHeight >= 38 ? 20 : 18;
  }

  build() {
    Row() {
      TextInput({ text: appStore.query, placeholder: 'Search' })
        .id('joplin-search')
        .placeholderColor(AppColors.placeholder)
        .fontSize(this.inputFont())
        .fontColor(AppColors.textPrimary)
        .backgroundColor(AppColors.transparent)
        .borderRadius(0)
        .padding(0)
        .height(this.inputHeight())
        .layoutWeight(1)
        .caretColor(AppColors.accent)
        .enterKeyType(EnterKeyType.Search)
        .onChange((value: string) => {
          appStore.setQuery(value);
        })
        .onFocus(() => {
          this.focused = true;
        })
        .onBlur(() => {
          this.focused = false;
        })

      if (appStore.query.length > 0) {
        Row() {
          AppIcon({ name: 'close', iconSize: 13, color: AppColors.textMuted })
        }
        .width(22)
        .height(22)
        .justifyContent(FlexAlign.Center)
        .borderRadius(11)
        .onClick(() => {
          appStore.clearQuery();
        })
        .accessibilityText('Clear search')
      }

      AppIcon({
        name: 'search',
        iconSize: this.glyphSize(),
        color: AppColors.accent
      })
    }
    .width('100%')
    .height(this.fieldHeight)
    .padding({ left: 9, right: 6 })
    .backgroundColor(AppColors.white)
    .border({ width: 1, color: this.focused ? AppColors.accent : '#C9CDD4' })
    .borderRadius(4)
  }
}
