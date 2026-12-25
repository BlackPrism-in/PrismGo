import { Phone } from 'lucide-react';
import { Link } from 'react-router';
import { formatDay, formatTime } from '../lib/format';
import type { TripRequest } from '../lib/types';
import { nextStep } from './NextStep';
import { Plate } from './Plate';
import { RouteLine, TripProgress } from './Route';
import { ButtonLink } from './ui';

/** The trip someone is about to take, with everything they need at the kerb. */
export function TripTicket({ request: r }: { request: TripRequest }) {
  return (
    <article className="overflow-hidden rounded-[1.25rem] border border-line bg-surface">
      <div className="grid gap-6 p-5 sm:p-7 md:grid-cols-[13rem_minmax(0,1fr)]">
        <div>
          <div className="text-3xl font-extrabold tracking-tight">{formatTime(r.startAt)}</div>
          <div className="font-semibold text-fg-2">{formatDay(r.startAt)}</div>
        </div>
        <RouteLine pickup={r.pickup} drop={r.drop} size="lg" />
      </div>
      <div className="px-3 pb-5 sm:px-6">
        <TripProgress status={r.status} />
        <p className="mt-5 px-2 text-fg-2">{nextStep(r)}</p>
      </div>
      <div className="flex flex-wrap items-center gap-x-5 gap-y-3 ticket-tear relative bg-sunken px-5 py-4 sm:px-6">
        {r.trip && (
          <>
            <Plate regNo={r.trip.vehicle.regNo} size="lg" />
            <div className="min-w-0">
              <div className="font-semibold">{r.trip.driver.name}</div>
              <div className="text-xs text-fg-3">{r.trip.vehicle.type}</div>
            </div>
            <a
              href={`tel:${r.trip.driver.phone}`}
              className="inline-flex min-h-10 items-center gap-2 rounded-md border border-line-strong bg-surface px-4 pt-0.5 font-semibold hover:bg-canvas"
            >
              <Phone aria-hidden size={16} />
              Call driver
            </a>
          </>
        )}
        {r.status === 'in_progress' ? (
          <ButtonLink to={`/requests/${r.id}`} className="ml-auto">
            Follow on the map
          </ButtonLink>
        ) : (
          <Link
            viewTransition
            to={`/requests/${r.id}`}
            className="ml-auto inline-flex min-h-10 items-center font-semibold text-route underline underline-offset-4"
          >
            Trip details
          </Link>
        )}
      </div>
    </article>
  );
}
