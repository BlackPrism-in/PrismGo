import type { ReactNode } from 'react';
import { Logo } from './Logo';
import { CityMap } from './motion/CityMap';

const focus = (width: number): [number, number] => [width < 768 ? 0.6 : 0.5, 0.5];

/** Signed-out screens: a car crossing the city beside (or above) one short form. */
export function SignFrame({ children }: { children: ReactNode }) {
  return (
    <div className="flex min-h-dvh flex-col bg-surface md:flex-row">
      <div className="relative flex min-h-56 flex-col overflow-hidden bg-sign-2 px-6 py-6 text-on-sign md:w-[54%] md:px-12 md:py-12">
        <CityMap focus={focus} className="absolute inset-0" />
        <div aria-hidden className="sign-shade absolute inset-0" />
        <a href="/" aria-label="PrismGo home" className="relative w-fit">
          <Logo className="text-xl md:text-2xl" />
        </a>
        <p className="relative mt-auto max-w-md pt-10 text-2xl font-extrabold tracking-tight text-balance md:text-[4.25rem] md:leading-none">
          Where are you headed?
        </p>
      </div>
      <main className="flex flex-1 items-start justify-center px-6 py-10 md:items-center">
        <div className="w-full max-w-sm">{children}</div>
      </main>
    </div>
  );
}
