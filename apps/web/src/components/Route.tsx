import { splitPlace, STATUS, stopReached, STOPS } from '../lib/trip';
import type { Place, RequestStatus } from '../lib/types';
import { Badge } from './ui';
import { CarTop } from './ui/sliders';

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
        <span className="route-draw my-0.5 w-[3px] flex-1 rounded-full bg-route" />
        <span className="route-stop mb-[1.15rem] h-3 w-3 shrink-0 rounded-[2px] bg-action" />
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
  const share = reached / (STOPS.length - 1);
  return (
    <div className="relative">
      <div aria-hidden className="absolute top-3.5 right-[10%] left-[10%] h-1 rounded-full bg-line">
        <span
          className="ride-fill block h-full rounded-full bg-route"
          style={{ width: `${share * 100}%` }}
        />
      </div>
      <span
        aria-hidden
        className={`ride-car absolute top-0 z-[1] flex h-8 w-11 -translate-x-1/2 items-center justify-center rounded-full bg-[#0b5f4b] ${
          status === 'in_progress' ? 'ride-live' : ''
        }`}
        style={{ left: `${10 + share * 80}%` }}
      >
        <CarTop size={27} />
      </span>
      <ol className="grid grid-cols-5" aria-label={`Progress: ${STATUS[status].label}`}>
        {STOPS.map((label, i) => (
          <li
            key={label}
            aria-current={i === reached ? 'step' : undefined}
            className="relative flex flex-col items-center text-center"
          >
            <span aria-hidden className="flex h-8 items-center">
              <span
                className={`h-3.5 w-3.5 border-[3px] ${i === STOPS.length - 1 ? 'rounded-[3px]' : 'rounded-full'} ${
                  i <= reached ? 'border-route bg-route' : 'border-line-strong bg-surface'
                }`}
              />
            </span>
            <span
              className={`mt-1.5 text-[0.6875rem] leading-tight sm:text-xs ${
                i === reached ? 'font-bold text-fg' : i < reached ? 'text-fg-2' : 'text-fg-3'
              }`}
            >
              {label}
            </span>
          </li>
        ))}
      </ol>
    </div>
  );
}

export function StatusPill({ status }: { status: RequestStatus }) {
  const s = STATUS[status];
  return <Badge tone={s.tone}>{s.label}</Badge>;
}
