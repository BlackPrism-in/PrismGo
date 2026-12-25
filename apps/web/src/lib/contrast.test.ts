import { expect, it } from 'vitest';
import css from '../index.css?raw';

/** Guards the design tokens: text pairs stay at WCAG AA (4.5:1), control borders at 3:1. */
const read = (block: string) =>
  Object.fromEntries(
    [...block.matchAll(/--c-([\w-]+):\s*(#[0-9a-f]{6})/g)].map((m) => [m[1], m[2]]),
  );
const light = read(css.slice(0, css.indexOf('@media (prefers-color-scheme: dark)')));
const dark = {
  ...light,
  ...read(css.slice(css.indexOf('@media (prefers-color-scheme: dark)'), css.indexOf('@theme'))),
};

function luminance(hex: string) {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const c = parseInt(hex.slice(i, i + 2), 16) / 255;
    return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r! + 0.7152 * g! + 0.0722 * b!;
}
const ratio = (a: string, b: string) => {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi! + 0.05) / (lo! + 0.05);
};

const TEXT: [string, string][] = [
  ...['canvas', 'surface', 'sunken'].flatMap((bg) =>
    ['fg', 'fg-2', 'fg-3', 'route', 'action-ink', 'bad', 'wait'].map(
      (fg) => [fg, bg] as [string, string],
    ),
  ),
  ['on-action', 'action'],
  ['on-action', 'action-hover'],
  ['action-ink', 'action-soft'],
  ['route', 'route-soft'],
  ['wait', 'wait-soft'],
  ['bad', 'bad-soft'],
  ['fg', 'route-soft'],
  ['fg', 'wait-soft'],
  ['on-sign', 'sign'],
  ['on-sign-2', 'sign'],
  ['on-sign', 'sign-2'],
  ['sign-mark', 'sign'],
];

it.each([
  ['light', light],
  ['dark', dark],
])('%s theme pairs are readable', (_, t) => {
  const failures = [
    ...TEXT.map(([fg, bg]) => [`${fg} on ${bg}`, ratio(t[fg]!, t[bg]!), 4.5] as const),
    ...['canvas', 'surface'].map(
      (bg) => [`line-strong on ${bg}`, ratio(t['line-strong']!, t[bg]!), 3] as const,
    ),
  ].filter(([, r, min]) => !(r >= min));
  expect(failures.map(([n, r]) => `${n} ${r.toFixed(2)}`)).toEqual([]);
});
