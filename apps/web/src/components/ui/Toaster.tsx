import { useSyncExternalStore } from 'react';
import { Link } from 'react-router';
import { CarTop } from './sliders';
import { currentToast, onToast } from '../../lib/toast';

export function Toaster() {
  const t = useSyncExternalStore(onToast, currentToast);
  return (
    <div
      role="status"
      aria-live="polite"
      className="pointer-events-none fixed inset-x-4 bottom-20 z-30 flex justify-center md:bottom-6"
    >
      {t && (
        <div
          key={t.id}
          className="pointer-events-auto flex items-center gap-4 rounded-full bg-sign py-2.5 pr-5 pl-2.5 toast-in text-sm font-semibold text-on-sign shadow-lg"
        >
          <span
            aria-hidden
            className="flex h-8 w-11 items-center justify-center rounded-full bg-sign-2"
          >
            <CarTop size={26} />
          </span>
          {t.text}
          {t.link && (
            <Link to={t.link.to} className="text-sign-mark underline underline-offset-4">
              {t.link.label}
            </Link>
          )}
        </div>
      )}
    </div>
  );
}
