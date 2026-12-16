import { appStore } from '../store/AppStore';
import { DialogType, uiStore } from '../store/UiStore';
import { AppColors } from '../core/Theme';
import { formatNoteDate } from '../core/TimeFormat';
import { Notebook, TagCount } from '../model/Models';
import { AppIcon } from './AppIcon';
import { AppIconButton } from './AppIconButton';
import { SidebarItem } from './SidebarItem';

/**
 * Desktop notebook/tag rail in Joplin's layout. It is also the content of the
 * slide-over drawer on tablet and phone. The rail deliberately has no brand
 * header or logo; the window title identifies the app.
 */
@ComponentV2
export struct Sidebar {
  @Param drawerMode: boolean = false;
  @Local headerHovered: boolean = false;

  private allNotesSelected(): boolean {
    return appStore.query === '' && appStore.selectedTag === '' && appStore.selectedNotebookId === '';
  }

  private notebookSelected(notebookId: string): boolean {
    return appStore.query === '' && appStore.selectedTag === '' &&
      appStore.selectedNotebookId === notebookId;
  }

  private tagSelected(tag: string): boolean {
    return appStore.query === '' && appStore.selectedTag.toLowerCase() === tag.toLowerCase();
  }

  private showCreate(): boolean {
    return this.drawerMode || this.headerHovered;
  }

  private lastSavedLabel(): string {
    if (appStore.storageError.length > 0) {
      return 'Not saved';
    }
    if (appStore.lastSavedAt <= 0) {
      return 'Not yet';
    }
    return formatNoteDate(appStore.lastSavedAt);
  }

  build() {
    Column() {
      Row() {
        AppIcon({ name: 'notes', iconSize: 20, color: '#E7E9ED' })
        Text('NOTEBOOKS')
          .fontSize(15.5)
          .fontWeight(FontWeight.Bold)
          .fontColor('#F0F1F4')
          .letterSpacing(0.3)
          .margin({ left: 9 })
        Blank()
        if (this.showCreate()) {
          AppIconButton({
            icon: 'add',
            buttonSize: 28,
            iconSize: 18,
            color: AppColors.sidebarText,
            hoverBg: AppColors.sidebarHover,
            label: 'New notebook',
            onTap: () => {
              uiStore.openDialog(DialogType.NEW_NOTEBOOK);
            }
          })
        }
      }
      .width('100%')
      .height(56)
      .padding({ left: 20, right: this.drawerMode ? 50 : 12, top: 2 })
      .alignItems(VerticalAlign.Center)
      .onHover((isHover: boolean) => {
        this.headerHovered = isHover;
      })

      Scroll() {
        Column() {
          SidebarItem({
            icon: 'notes',
            title: 'All notes',
            selected: this.allNotesSelected(),
            mutedLabel: true,
            inset: 44,
            iconSize: 16,
            iconGap: 3,
            onTap: () => {
              uiStore.pickAllNotes();
            }
          })

          ForEach(appStore.topLevelNotebooks(), (notebook: Notebook) => {
            Column() {
              SidebarItem({
                title: notebook.title,
                countLabel: appStore.notebookCount(notebook.id).toString(),
                selected: this.notebookSelected(notebook.id),
                hasChildren: appStore.childNotebooks(notebook.id).length > 0,
                expanded: appStore.isNotebookExpanded(notebook.id),
                onTap: () => {
                  uiStore.pickNotebook(notebook.id);
                },
                onToggleExpand: () => {
                  appStore.toggleNotebookExpanded(notebook.id);
                }
              })

              if (appStore.isNotebookExpanded(notebook.id)) {
                ForEach(appStore.childNotebooks(notebook.id), (child: Notebook) => {
                  SidebarItem({
                    title: child.title,
                    countLabel: appStore.notebookCount(child.id).toString(),
                    selected: this.notebookSelected(child.id),
                    indent: 1,
                    onTap: () => {
                      uiStore.pickNotebook(child.id);
                    }
                  })
                }, (child: Notebook) => child.id)
              }
            }
            .width('100%')
          }, (notebook: Notebook) => notebook.id)

          Row() {
            AppIcon({ name: 'label', iconSize: 19, color: AppColors.sidebarIcon })
            Text('TAGS')
              .fontSize(15.5)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F0F1F4')
              .letterSpacing(0.3)
              .margin({ left: 9 })
          }
          .width('100%')
          .height(48)
          .padding({ left: 20, right: 16 })
          .alignItems(VerticalAlign.Center)
          .margin({ top: 20 })

          ForEach(appStore.allTags(), (tag: TagCount) => {
            SidebarItem({
              title: tag.name,
              countLabel: tag.count.toString(),
              selected: this.tagSelected(tag.name),
              onTap: () => {
                uiStore.pickTag(tag.name);
              }
            })
          }, (tag: TagCount) => tag.name.toLowerCase())

          if (appStore.allTags().length === 0) {
            Text('No tags yet')
              .fontSize(13)
              .fontColor(AppColors.sidebarMuted)
              .padding({ left: 44, top: 4, bottom: 8 })
              .width('100%')
          }
        }
        .width('100%')
        .padding({ bottom: 12 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      Column() {
        Text('Local notes: ' + appStore.notes.length.toString() + '.')
          .fontSize(12)
          .lineHeight(19)
          .fontColor('#9A9EA5')
          .width('100%')
        Text(appStore.storageError.length > 0 ? 'Saving failed:' : 'Last saved:')
          .fontSize(12)
          .lineHeight(19)
          .fontColor(appStore.storageError.length > 0 ? AppColors.danger : '#9A9EA5')
          .width('100%')
        Text(this.lastSavedLabel())
          .fontSize(12)
          .lineHeight(19)
          .fontColor(appStore.storageError.length > 0 ? AppColors.danger : '#9A9EA5')
          .width('100%')
        Text('(local only)')
          .fontSize(12)
          .lineHeight(19)
          .fontColor('#9A9EA5')
          .width('100%')
        Text('Sync not configured.')
          .fontSize(12)
          .lineHeight(19)
          .fontColor('#9A9EA5')
          .width('100%')

        Row() {
          AppIcon({ name: 'sync', iconSize: 18, color: AppColors.white })
          Text('Synchronise')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.white)
            .margin({ left: 9 })
        }
        .width('100%')
        .height(46)
        .padding({ left: 11, right: 12 })
        .margin({ top: 14 })
        .border({ width: 1.4, color: '#E2E4E8' })
        .borderRadius(4)
        .onClick(() => {
          uiStore.openSettings();
        })
        .accessibilityText('Synchronise and settings')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 18, right: 16, top: 12, bottom: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.sidebarBg)
  }
}
