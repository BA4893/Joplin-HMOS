import type Want from '@ohos.app.ability.Want';

/**
 * Carries launcher shortcut actions from RnohEntryAbility to the RN bridge.
 *
 * The static shortcuts in resources/base/profile/shortcuts_config.json pass
 * quickAction=newNote or quickAction=newTodo in the launch Want. A running
 * ability receives the second case through onNewWant; the Joplin renderer polls
 * JoplinHarmony.consumeShortcutAction() and executes Joplin's own newNote
 * command for each queued action.
 */
export class JoplinShortcutActions {
  private static pending: string[] = [];

  static record(want: Want): string {
    const action = want.parameters?.quickAction as string | undefined;
    if (action === 'newNote' || action === 'newTodo') {
      JoplinShortcutActions.pending.push(action);
      return action;
    }
    return '';
  }

  static consume(): string {
    const action = JoplinShortcutActions.pending.shift();
    return action === undefined ? '' : action;
  }
}
