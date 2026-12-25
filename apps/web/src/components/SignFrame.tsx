import type { ReactNode } from 'react';
import { Logo } from './Logo';

/** Signed-out screens: the road sign beside (or above) one short form. */
export function SignFrame({ children }: { children: ReactNode }) {
  return (
    <div className="flex min-h-dvh flex-col bg-surface md:flex-row">
      <div className="flex flex-col justify-between bg-sign px-6 py-6 text-on-sign md:w-[44%] md:px-12 md:py-12">
        <Logo className="text-xl md:text-2xl" />
        <p className="mt-6 max-w-md text-2xl font-extrabold text-balance md:mt-auto md:text-3xl">
          Where are you headed?
        </p>
        <p className="mt-2 max-w-sm text-on-sign-2 md:mt-5 md:text-base">
          Request a vehicle, see who is driving, and follow the trip.
        </p>
      </div>
      <main className="flex flex-1 items-start justify-center px-6 py-10 md:items-center">
        <div className="w-full max-w-sm">{children}</div>
      </main>
    </div>
  );
}
