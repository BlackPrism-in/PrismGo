import { afterEach, expect, it } from 'vitest';
import { isDark, setPreferences } from './preferences';

afterEach(() => setPreferences({ theme: 'device', map: 'app' }));

it('follows the device until someone chooses', () => {
  expect(isDark({ theme: 'device', map: 'app' }, true)).toEqual({ app: true, map: true });
  expect(isDark({ theme: 'device', map: 'app' }, false)).toEqual({ app: false, map: false });
  expect(isDark({ theme: 'light', map: 'app' }, true)).toEqual({ app: false, map: false });
});

it('keeps the map light in a dark app, and the other way round', () => {
  expect(isDark({ theme: 'dark', map: 'light' }, false)).toEqual({ app: true, map: false });
  expect(isDark({ theme: 'light', map: 'dark' }, false)).toEqual({ app: false, map: true });
});

it('applies a choice at once and remembers it', () => {
  setPreferences({ theme: 'dark', map: 'light' });
  expect(document.documentElement.dataset).toMatchObject({ theme: 'dark', map: 'light' });
  expect(localStorage.getItem('prismgo.theme')).toBe('dark');
  expect(localStorage.getItem('prismgo.map')).toBe('light');
});
