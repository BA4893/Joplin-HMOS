import { AppColors } from '../core/Theme';

/**
 * Small labelled action button used by empty states, dialogs and sheets.
 * `kind` selects between accent, outline, danger and quiet treatments.
 */
@ComponentV2
export struct AppButton {
  @Param label: string = '';
  @Param kind: string = 'primary';
  @Param buttonHeight: number = 34;
  @Event onTap: () => void = () => {
  };
  @Local hovered: boolean = false;

  private buttonBackground(): string {
    if (this.kind === 'primary') {
      return this.hovered ? AppColors.accentPressed : AppColors.accent;
    }
    if (this.kind === 'danger') {
      return this.hovered ? '#C24743' : AppColors.danger;
    }
    if (this.kind === 'outline') {
      return this.hovered ? AppColors.hoverNeutral : AppColors.white;
    }
    return this.hovered ? AppColors.hoverNeutral : AppColors.transparent;
  }

  private buttonForeground(): string {
    if (this.kind === 'primary' || this.kind === 'danger') {
      return AppColors.white;
    }
    if (this.kind === 'danger-outline') {
      return AppColors.danger;
    }
    return AppColors.textSecondary;
  }

  build() {
    Button(this.label)
      .type(ButtonType.Normal)
      .stateEffect(true)
      .height(this.buttonHeight)
      .backgroundColor(this.buttonBackground())
      .fontColor(this.buttonForeground())
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .borderRadius(6)
      .border({
        width: this.kind === 'outline' || this.kind === 'danger-outline' ? 1 : 0,
        color: this.kind === 'danger-outline' ? '#E4B8B6' : AppColors.lineStrong
      })
      .padding({ left: 16, right: 16 })
      .onClick(() => {
        this.onTap();
      })
      .onHover((isHover: boolean) => {
        this.hovered = isHover;
      })
  }
}
