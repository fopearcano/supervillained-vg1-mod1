import { Capacitor, registerPlugin } from '@capacitor/core';

/** The app's own native plugin (android/.../QuitPlugin.java, ios/App/App/AppQuitPlugin.swift). */
interface AppQuitPlugin {
  quit(): Promise<void>;
  openUrl(options: { url: string }): Promise<void>;
  /** Android: turn with the phone (its auto-rotate decides) or stay portrait. */
  setOrientation(options: { auto: boolean }): Promise<void>;
}

const AppQuit = registerPlugin<AppQuitPlugin>('AppQuit');

/**
 * Closes the app on Android. Returns false in a browser, which cannot close its tab, and on iOS,
 * where apps do not close themselves: the caller shows its goodbye card instead.
 */
export function quitApp(): boolean {
  if (Capacitor.getPlatform() !== 'android') return false;
  void AppQuit.quit().catch(() => {});
  return true;
}

/** The game runs as the Android or iOS app (not in a browser). */
export function isNativeApp(): boolean {
  return Capacitor.isNativePlatform();
}

/**
 * OPTIONS > LANDSCAPE on Android: `auto`, the app turns with the phone while its auto-rotate is on
 * (and stays as the phone is locked when it is off); otherwise it stays portrait. A browser and
 * the iOS app (portrait only, Info.plist) are left as they are.
 */
export function setAutoRotate(auto: boolean): void {
  if (Capacitor.getPlatform() !== 'android') return;
  void AppQuit.setOrientation({ auto }).catch(() => {});
}

/** Opens a web link: in the phone's browser on Android and iOS, in a new tab in a browser. */
export function openUrl(url: string): void {
  if (Capacitor.isNativePlatform()) {
    void AppQuit.openUrl({ url }).catch(() => {
      window.location.href = url;
    });
    return;
  }
  window.open(url, '_blank', 'noopener,noreferrer');
}
