import { splitPlace, STATUS, stopReached, STOPS } from '../lib/trip';
import type { Place, RequestStatus } from '../lib/types';
import { Badge } from './ui';

/** Pickup and drop, joined by the line the vehicle will drive. */
export function RouteLine({
  pickup,
  drop,
  size = 'md',
}: {
  pickup: Place;
  drop: Place;
  size?: 'md' | 'lg';
}) {
  const stop = (p: Place, label: string) => {
    const { name, area } = splitPlace(p);
    return (
      <div className="min-w-0">
        <span className="sr-only">{label}: </span>
        <div className={`truncate font-bold ${size === 'lg' ? 'text-lg' : ''}`} title={p.address}>
          {name}
        </div>
        {area && <div className="truncate text-xs text-fg-3">{area}</div>}
      </div>
    );
  };
  return (
    <div className="grid grid-cols-[14px_minmax(0,1fr)] gap-x-3">
      <div aria-hidden className="relative row-span-2 flex flex-col items-center py-[5px]">
        <span className="h-3 w-3 shrink-0 rounded-full border-[3px] border-route" />
        <span className="my-0.5 w-[3px] flex-1 rounded-full bg-route" />
        <span className="mb-[1.15rem] h-3 w-3 shrink-0 rounded-[2px] bg-route" />
      </div>
      {stop(pickup, 'Pickup')}
      <div className="pt-2.5">{stop(drop, 'Drop')}</div>
    </div>
  );
}

/** Where a trip is on its way from request to done. Trips that ended early show why instead. */
export function TripProgress({ status }: { status: RequestStatus }) {
  const reached = stopReached(status);
  if (reached < 0) return <StatusPill status={status} />;
  return (
    <ol className="flex w-full" aria-label={`Progress: ${STATUS[status].label}`}>
      {STOPS.map((label, i) => {
        const done = i <= reached;
        const here = i === reached;
        return (
          <li
            key={label}
            aria-current={here ? 'step' : undefined}
            className="relative flex-1 last:flex-none"
          >
            <div className="flex h-4 items-center" aria-hidden>
              <span
                className={`z-[1] shrink-0 rounded-full ${
                  here
                    ? 'h-4 w-4 border-4 border-route bg-surface'
                    : done
                      ? 'mx-0.5 h-3 w-3 bg-route'
                      : 'mx-0.5 h-3 w-3 border-2 border-line-strong bg-surface'
                }`}
              />
              {i < STOPS.length - 1 && (
                <span className={`h-[3px] flex-1 ${i < reached ? 'bg-route' : 'bg-line'}`} />
              )}
            </div>
            <span
              className={`mt-1.5 block pr-2 text-xs leading-tight ${
                here ? 'font-bold text-fg' : done ? 'text-fg-2' : 'text-fg-3'
              }`}
            >
              {label}
            </span>
          </li>
        );
      })}
    </ol>
  );
}

export function StatusPill({ status }: { status: RequestStatus }) {
  const s = STATUS[status];
  return <Badge tone={s.tone}>{s.label}</Badge>;
}
