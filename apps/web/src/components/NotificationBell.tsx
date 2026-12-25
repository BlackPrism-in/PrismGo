import { useQueryClient } from '@tanstack/react-query';
import { Bell } from 'lucide-react';
import { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router';
import { post } from '../lib/api';
import { timeAgo } from '../lib/format';
import { keys, useNotifications } from '../lib/queries';
import { Button } from './ui';

export function NotificationBell() {
  const [open, setOpen] = useState(false);
  const { data } = useNotifications();
  const qc = useQueryClient();
  const navigate = useNavigate();
  const ref = useRef<HTMLDivElement>(null);
  const unread = data?.filter((n) => !n.readAt).length ?? 0;

  useEffect(() => {
    if (!open) return;
    const close = (e: MouseEvent) => {
      if (!ref.current?.contains(e.target as Node)) setOpen(false);
    };
    const esc = (e: KeyboardEvent) => e.key === 'Escape' && setOpen(false);
    document.addEventListener('mousedown', close);
    document.addEventListener('keydown', esc);
    return () => {
      document.removeEventListener('mousedown', close);
      document.removeEventListener('keydown', esc);
    };
  }, [open]);

  async function openItem(id: string, requestId: string | null | undefined) {
    setOpen(false);
    await post(`/notifications/${id}/read`);
    void qc.invalidateQueries({ queryKey: keys.notifications });
    if (requestId) void navigate(`/requests/${requestId}`);
  }

  async function readAll() {
    await post('/notifications/read-all');
    void qc.invalidateQueries({ queryKey: keys.notifications });
  }

  return (
    <div ref={ref}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        aria-label={unread ? `Alerts, ${unread} unread` : 'Alerts'}
        aria-expanded={open}
        className="relative flex h-11 w-11 items-center justify-center rounded-md text-on-sign-2 hover:bg-sign-2 hover:text-on-sign focus-visible:outline-sign-mark"
      >
        <Bell aria-hidden size={20} />
        {unread > 0 && (
          <span className="absolute top-0.5 right-0 min-w-5 rounded-full bg-action px-1 pt-px text-center text-xs leading-5 font-bold text-on-action">
            {unread > 9 ? '9+' : unread}
          </span>
        )}
      </button>
      {open && (
        <div className="fixed inset-x-3 top-16 z-30 overflow-hidden rounded-lg border border-line bg-surface text-fg shadow-xl md:inset-x-auto md:top-3 md:left-[15.5rem] md:w-96">
          <div className="flex min-h-12 items-center justify-between border-b border-line pr-2 pl-4">
            <h2 className="pt-0.5 text-base font-bold">Alerts</h2>
            {unread > 0 && (
              <Button variant="quiet" onClick={() => void readAll()}>
                Mark all read
              </Button>
            )}
          </div>
          <ul className="max-h-[70dvh] divide-y divide-line overflow-y-auto">
            {!data?.length && (
              <li className="px-4 py-6 text-fg-2">
                Nothing yet. Approvals, vehicle bookings and trip updates show up here.
              </li>
            )}
            {data?.map((n) => (
              <li key={n.id}>
                <button
                  type="button"
                  onClick={() => void openItem(n.id, n.requestId)}
                  className="grid w-full grid-cols-[10px_minmax(0,1fr)] gap-x-3 px-4 py-3 text-left hover:bg-sunken"
                >
                  <span className="pt-1.5">
                    {!n.readAt && (
                      <span
                        role="img"
                        aria-label="Unread"
                        className="block h-2.5 w-2.5 rounded-full bg-action"
                      />
                    )}
                  </span>
                  <span>
                    <span className={`block ${n.readAt ? 'text-fg-2' : 'font-bold'}`}>
                      {n.title}
                    </span>
                    <span className="block text-xs text-fg-2">
                      {n.body.replaceAll(' · ', ', ')}
                    </span>
                    <span className="mt-0.5 block text-xs text-fg-3">{timeAgo(n.createdAt)}</span>
                  </span>
                </button>
              </li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}
