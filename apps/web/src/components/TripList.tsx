import type { ReactNode } from 'react';
import { Link } from 'react-router';
import { formatDay, formatTime } from '../lib/format';
import { people, splitPlace } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { Plate } from './Plate';
import { StatusPill } from './Route';
import { EmptyState, Skeleton } from './ui';

/** Trips as a departure board: time first, then the route, then who or which car. */
export function TripList({
  trips,
  empty,
  emptyAction,
  showRequester = false,
  showStatus = true,
  extra,
}: {
  trips: TripRequest[] | undefined;
  empty: ReactNode;
  emptyAction?: ReactNode;
  showRequester?: boolean;
  showStatus?: boolean;
  extra?: (r: TripRequest) => ReactNode;
}) {
  if (!trips) return <Skeleton />;
  if (trips.length === 0) return <EmptyState action={emptyAction}>{empty}</EmptyState>;
  return (
    <ul className="arrive divide-y divide-line overflow-hidden rounded-lg border border-line bg-surface">
      {trips.map((r) => (
        <li
          key={r.id}
          className="relative flex flex-wrap items-center gap-x-5 gap-y-3 px-4 py-4 transition-colors hover:bg-route-soft sm:px-5"
        >
          <div className="w-22 shrink-0">
            <div className="font-bold">{formatTime(r.startAt)}</div>
            <div className="text-xs text-fg-3">{formatDay(r.startAt)}</div>
          </div>
          <div className="min-w-0 flex-1 basis-52">
            <Link
              viewTransition
              to={`/requests/${r.id}`}
              className="block font-semibold after:absolute after:inset-0 after:content-['']"
            >
              {splitPlace(r.pickup).name} to {splitPlace(r.drop).name}
            </Link>
            <div className="truncate text-xs text-fg-3">
              {[showRequester && r.requester.name, people(r.passengers), r.purpose]
                .filter(Boolean)
                .join(', ')}
            </div>
          </div>
          {r.trip && r.status !== 'cancelled' && (
            <div className="flex items-center gap-3">
              <Plate regNo={r.trip.vehicle.regNo} size="sm" />
              <span className="hidden text-xs text-fg-2 lg:inline">{r.trip.driver.name}</span>
            </div>
          )}
          {showStatus && <StatusPill status={r.status} />}
          {extra && <div className="relative z-[1] flex gap-2">{extra(r)}</div>}
        </li>
      ))}
    </ul>
  );
}
