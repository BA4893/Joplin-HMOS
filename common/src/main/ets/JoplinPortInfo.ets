/**
 * Shared host-side information for both HarmonyOS entries.
 *
 * Runtime-specific Joplin code (Electron for 2-in-1, React Native/RNOH for
 * phone and tablet) is deliberately kept out of this HAR; it belongs to the
 * individual entries. This module exists to prove cross-entry sharing and to
 * provide a stable home for host constants that both entries genuinely need.
 */
export class JoplinPortInfo {
  static readonly portName: string = 'Joplin for HarmonyOS';
  static readonly phase: string = 'Phase 1 skeleton';
  static readonly commonVersion: string = '1.0.0';
  static readonly desktopRuntime: string = 'HarmonyOS-adapted Electron + Joplin Desktop';
  static readonly mobileRuntime: string = 'RNOH (ContentSlot) + Joplin Mobile';
}
