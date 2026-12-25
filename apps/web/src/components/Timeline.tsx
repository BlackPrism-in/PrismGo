import { formatDateTime } from '../lib/format';
import type { TimelineEntry } from '../lib/types';

const LABELS: Record<TimelineEntry['type'], string> = {
  created: 'Request created',
  submitted: 'Sent for approval',
  auto_approved: 'Approved (requested by an HOD)',
  approved: 'Approved',
  rejected: 'Not approved',
  assigned: 'Vehicle booked',
  reassigned: 'Vehicle or driver changed',
  started: 'Trip started',
  picked_up: 'Picked up',
  dropped: 'Dropped off',
  ended: 'Trip completed',
  gps_lost: 'GPS signal lost',
  cancelled: 'Cancelled',
};

/** What happened, latest first. */
export function Timeline({ entries }: { entries: TimelineEntry[] }) {
  const latestFirst = [...entries].reverse();
  return (
    <ol>
      {latestFirst.map((e, i) => (
        <li
          key={`${e.type}-${e.at}-${i}`}
          className="grid grid-cols-[14px_minmax(0,1fr)] gap-x-3 last:[&_.rail]:hidden"
        >
          <div aria-hidden className="flex flex-col items-center pt-1">
            <span
              className={`h-3 w-3 shrink-0 rounded-full ${i === 0 ? 'bg-route' : 'border-2 border-line-strong bg-surface'}`}
            />
            <span className="rail w-0.5 flex-1 bg-line" />
          </div>
          <div className="pb-5">
            <div className="font-semibold">{LABELS[e.type]}</div>
            <div className="text-xs text-fg-3">
              {formatDateTime(e.at)}
              {e.actorName && ` by ${e.actorName}`}
            </div>
            {e.note && <p className="mt-1 text-fg-2">“{e.note.replace(' · ', ', ')}”</p>}
          </div>
        </li>
      ))}
    </ol>
  );
}
