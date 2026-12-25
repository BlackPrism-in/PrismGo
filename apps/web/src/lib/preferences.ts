import { useSyncExternalStore } from 'react';

/** How PrismGo looks on this device. Kept in the browser, not on the account. */
export type ThemeChoice = 'device' | 'light' | 'dark';
export type MapChoice = 'app' | 'light' | 'dark';
export interface Preferences {
  theme: ThemeChoice;
  map: MapChoice;
}

const NIGHT = '(prefers-color-scheme: dark)';
const listeners = new Set<() => void>();

function read<T extends string>(key: string, allowed: readonly T[]): T {
  try {
    const saved = localStorage.getItem(key) as T | null;
    if (saved && allowed.includes(saved)) return saved;
  } catch {
    // Storage is blocked: use the default.
  }
  return allowed[0]!;
}
const load = (): Preferences => ({
  theme: read('prismgo.theme', ['device', 'light', 'dark']),
  map: read('prismgo.map', ['app', 'light', 'dark']),
});

let current = load();

export function isDark({ theme, map }: Preferences, deviceDark: boolean) {
  const app = theme === 'device' ? deviceDark : theme === 'dark';
  return { app, map: map === 'app' ? app : map === 'dark' };
}

/** Puts the choice on <html>, where index.css reads it. */
function apply() {
  const dark = isDark(current, window.matchMedia?.(NIGHT).matches ?? false);
  document.documentElement.dataset['theme'] = dark.app ? 'dark' : 'light';
  document.documentElement.dataset['map'] = dark.map ? 'dark' : 'light';
  listeners.forEach((l) => l());
}

export function setPreferences(change: Partial<Preferences>) {
  current = { ...current, ...change };
  try {
    localStorage.setItem('prismgo.theme', current.theme);
    localStorage.setItem('prismgo.map', current.map);
  } catch {
    // Storage is blocked: the choice lasts until the page closes.
  }
  apply();
}

/** Call once at start: applies the choice, then follows the device and other tabs. */
export function startPreferences() {
  apply();
  window.matchMedia?.(NIGHT).addEventListener('change', apply);
  window.addEventListener('storage', () => {
    current = load();
    apply();
  });
}

function subscribe(cb: () => void) {
  listeners.add(cb);
  return () => listeners.delete(cb);
}
export const usePreferences = () => useSyncExternalStore(subscribe, () => current);
export const useMapIsDark = () =>
  useSyncExternalStore(subscribe, () => document.documentElement.dataset['map'] === 'dark');
