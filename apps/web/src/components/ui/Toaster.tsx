import { useSyncExternalStore } from 'react';
import { Link } from 'react-router';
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
          className="pointer-events-auto flex items-center gap-4 rounded-md bg-sign px-4 pt-3 pb-2.5 text-sm font-semibold text-on-sign shadow-lg"
        >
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
