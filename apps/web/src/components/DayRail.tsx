import { useEffect, useState } from 'react';
import { Link } from 'react-router';
import { formatTime, toLocalInput } from '../lib/format';
import { splitPlace } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { minutesOf } from '../lib/clock';
import { CarTop } from './ui/sliders';

const nowMinutes = () => minutesOf(toLocalInput(new Date().toISOString()).slice(11, 16));

/** Today from midnight to midnight: the car is now, the stops are pickups still to come or done. */
export function DayRail({ trips }: { trips: TripRequest[] }) {
  const [now, setNow] = useState(nowMinutes);
  useEffect(() => {
    const tick = setInterval(() => setNow(nowMinutes()), 30_000);
    return () => clearInterval(tick);
  }, []);
  const left = (m: number) => `calc(1.5rem + (100% - 3rem) * ${m / 1440})`;
  return (
    <div className="mt-6">
      <div className="relative h-12">
        <span
          aria-hidden
          className="day-track absolute inset-x-0 top-1/2 h-3 -translate-y-1/2 rounded-full"
        />
        {trips.map((r) => {
          const m = minutesOf(toLocalInput(r.startAt).slice(11, 16));
          const name = `${formatTime(r.startAt)}, ${splitPlace(r.pickup).name} to ${splitPlace(r.drop).name}`;
          return (
            <Link
              key={r.id}
              viewTransition
              to={`/requests/${r.id}`}
              aria-label={name}
              title={name}
              className="group absolute top-0 flex h-12 w-8 -translate-x-1/2 items-center justify-center focus-visible:outline-sign-mark"
              style={{ left: left(m) }}
            >
              <span className="route-stop h-5 w-5 rounded-[5px] border-[3px] border-on-sign bg-action transition-transform duration-200 ease-(--settle) group-hover:scale-135" />
            </Link>
          );
        })}
        <span
          aria-hidden
          className="ride-car pointer-events-none absolute top-1/2 flex h-10 w-10 -translate-1/2 items-center justify-center rounded-full bg-sign shadow-[0_0_0_3px_var(--c-on-sign)]"
          style={{ left: left(now) }}
        >
          <CarTop size={28} />
        </span>
      </div>
      <div aria-hidden className="mt-1 flex justify-between text-xs text-on-sign-2">
        <span>12 am</span>
        <span>6 am</span>
        <span>12 pm</span>
        <span>6 pm</span>
        <span>12 am</span>
      </div>
    </div>
  );
}
