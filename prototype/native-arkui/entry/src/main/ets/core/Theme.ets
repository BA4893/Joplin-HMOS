/**
 * Joplin for HarmonyOS — design tokens.
 *
 * The desktop palette follows Joplin's desktop layout: a charcoal notebook
 * rail, a cool grey note list and a white paper editor + preview surface. The
 * same tokens are reused by the phone and tablet shells.
 */
export class AppColors {
  static readonly accent: string = '#2E6BDC';
  static readonly accentPressed: string = '#245BC4';
  static readonly accentSoft: string = '#E8F0FD';
  static readonly accentText: string = '#2E6BDC';

  static readonly sidebarBg: string = '#313640';
  static readonly sidebarDeep: string = '#282D36';
  static readonly sidebarSelected: string = '#131314';
  static readonly sidebarHover: string = '#3A404B';
  static readonly sidebarLine: string = '#3D434E';
  static readonly sidebarText: string = '#E2E5EA';
  static readonly sidebarMuted: string = '#A6ACB5';
  static readonly sidebarIcon: string = '#C8CDD5';
  static readonly sidebarCount: string = '#A3A9B3';

  static readonly menuBg: string = '#FFFFFF';
  static readonly menuText: string = '#202020';
  static readonly menuHover: string = '#E5F1FB';

  static readonly listBg: string = '#F4F5F6';
  static readonly listSelected: string = '#E5E5E5';
  static readonly listHover: string = '#ECEDEF';
  static readonly listBorder: string = '#D7DADF';

  static readonly editorBg: string = '#FFFFFF';
  static readonly toolbarBg: string = '#F4F5F6';
  static readonly toolbarBorder: string = '#E2E4E8';
  static readonly line: string = '#E5E5E5';
  static readonly lineStrong: string = '#CED0D2';

  static readonly textPrimary: string = '#303236';
  static readonly textSecondary: string = '#5C6067';
  static readonly textMuted: string = '#8B9098';
  static readonly placeholder: string = '#999DA5';
  static readonly link: string = '#2E6BDC';
  static readonly danger: string = '#D65450';
  static readonly success: string = '#34A36A';
  static readonly warning: string = '#D99A2B';

  static readonly tableHead: string = '#F7F7F7';
  static readonly tableBorder: string = '#C9CDD3';
  static readonly codeBg: string = '#F3F5F8';
  static readonly chipBg: string = '#ECEEF1';
  static readonly chipText: string = '#4E5C6B';

  static readonly scrim: string = '#66000000';
  static readonly white: string = '#FFFFFF';
  static readonly transparent: string = '#00000000';
  static readonly checkboxBorder: string = '#7C8894';
  static readonly hoverNeutral: string = '#EEF1F5';
  static readonly disabled: string = '#C4CCD5';
}

export class AppMetrics {
  static readonly desktopBreakpoint: number = 1000;
  static readonly tabletBreakpoint: number = 680;
  static readonly menuBarHeight: number = 32;
  static readonly rowHeight: number = 54;
  static readonly sidebarRowHeight: number = 48;
  static readonly toolbarHeight: number = 56;
  static readonly tagsBarHeight: number = 42;
  static readonly topBarHeight: number = 56;
  static readonly paneGap: number = 8;
  static readonly dialogRadius: number = 14;
  static readonly radiusSm: number = 5;
  static readonly radiusMd: number = 8;
  static readonly radiusLg: number = 14;
  static readonly radiusPill: number = 999;
}
