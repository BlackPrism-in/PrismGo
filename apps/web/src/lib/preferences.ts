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
  const root = document.documentElement;
  const theme = dark.app ? 'dark' : 'light';
  const paint = () => {
    root.dataset['theme'] = theme;
    root.dataset['map'] = dark.map ? 'dark' : 'light';
    listeners.forEach((l) => l());
  };
  const changes = root.dataset['theme'] && root.dataset['theme'] !== theme;
  if (!changes || !document.startViewTransition) return paint();
  // The new colours spread out from the control that was touched (index.css).
  root.classList.add('theme-spread');
  void document
    .startViewTransition(paint)
    .finished.finally(() => root.classList.remove('theme-spread'));
}

/** Remembers where the last touch was, for the spread. */
function trackTouch(e: PointerEvent) {
  document.documentElement.style.setProperty('--spread-x', `${e.clientX}px`);
  document.documentElement.style.setProperty('--spread-y', `${e.clientY}px`);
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
  window.addEventListener('pointerdown', trackTouch, { passive: true });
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
