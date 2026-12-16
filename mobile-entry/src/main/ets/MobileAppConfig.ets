/**
 * Selects which React Native application the RNOH host loads.
 *
 * The Joplin app-mobile bundle, its native packages, bridge and
 * fonts/assets are wired into the host. Kept as a compile-time switch so the
 * validated hello bundle can still be used for isolated RNOH diagnostics.
 */
export class MobileAppConfig {
  static readonly useJoplinApp: boolean = true;
  static readonly appKey: string = 'Joplin';
  static readonly spikeBundleResource: string = 'bundle.harmony.js';
  static readonly joplinBundleResource: string = 'joplin.bundle.harmony.js';
}
