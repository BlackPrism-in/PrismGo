import { ChevronLeft, ChevronRight } from 'lucide-react';
import { useEffect, useState } from 'react';
import { Link } from 'react-router';
import { formatDay, formatTime } from '../lib/format';
import { useRequests, useVehicles } from '../lib/queries';
import { splitPlace } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { Plate } from './Plate';
import { Button, EmptyState, ErrorBanner, Skeleton } from './ui';

const FROM = 6;
const TO = 22;
const HOURS = Array.from({ length: (TO - FROM) / 2 + 1 }, (_, i) => FROM + i * 2);
const IST_OFFSET = 5.5 * 60 * 60 * 1000;
const DAY = 24 * 60 * 60 * 1000;

/** Midnight in India for a day `offset` days from now, as UTC ms. */
const dayStart = (now: number, offset: number) =>
  Math.floor((now + IST_OFFSET) / DAY + offset) * DAY - IST_OFFSET;

/** Who has which vehicle through the day: gaps are where the next trip fits. */
export function DayPlan() {
  const [offset, setOffset] = useState(0);
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 60_000);
    return () => clearInterval(timer);
  }, []);
  const vehicles = useVehicles();
  const assigned = useRequests('scope=all&status=assigned');
  const driving = useRequests('scope=all&status=in_progress');
  const done = useRequests('scope=all&status=completed');
  const error = vehicles.error ?? assigned.error ?? driving.error;
  if (error) return <ErrorBanner error={error} />;
  if (!vehicles.data || !assigned.data || !driving.data)
    return <Skeleton rows={4} className="h-12" />;

  const midnight = dayStart(now, offset);
  const open = midnight + FROM * 60 * 60 * 1000;
  const close = midnight + TO * 60 * 60 * 1000;
  const x = (ms: number) => ((Math.min(Math.max(ms, open), close) - open) / (close - open)) * 100;
  const trips = [...assigned.data, ...driving.data, ...(done.data ?? [])].filter(
    (r) =>
      r.trip && Date.parse(r.trip.scheduledStart) < close && Date.parse(r.trip.scheduledEnd) > open,
  );
  const fleet = vehicles.data.filter((v) => v.status !== 'inactive');
  const noon = new Date(midnight + 12 * 60 * 60 * 1000).toISOString();

  return (
    <section>
      <div className="mb-3 flex items-center gap-1">
        <Button
          variant="quiet"
          size="icon"
          aria-label="Previous day"
          onClick={() => setOffset(offset - 1)}
        >
          <ChevronLeft aria-hidden size={20} />
        </Button>
        <h2 className="min-w-28 text-center text-base font-bold" aria-live="polite">
          {formatDay(noon)}
        </h2>
        <Button
          variant="quiet"
          size="icon"
          aria-label="Next day"
          onClick={() => setOffset(offset + 1)}
        >
          <ChevronRight aria-hidden size={20} />
        </Button>
        {offset !== 0 && (
          <Button variant="quiet" onClick={() => setOffset(0)}>
            Back to today
          </Button>
        )}
      </div>
      {fleet.length === 0 ? (
        <EmptyState>Add vehicles to see their day here.</EmptyState>
      ) : (
        <div className="overflow-x-auto rounded-lg border border-line bg-surface">
          <div className="min-w-[46rem]">
            <div className="grid grid-cols-[10rem_1fr] border-b border-line text-xs text-fg-3">
              <span />
              <div className="relative h-8" aria-hidden>
                {HOURS.slice(0, -1).map((h) => (
                  <span
                    key={h}
                    className="absolute top-2.5"
                    style={{ left: `${((h - FROM) / (TO - FROM)) * 100}%` }}
                  >
                    {h % 12 || 12} {h < 12 ? 'am' : 'pm'}
                  </span>
                ))}
              </div>
            </div>
            {fleet.map((v) => {
              const mine = trips.filter((r) => r.trip!.vehicle.id === v.id);
              return (
                <div
                  key={v.id}
                  className="grid grid-cols-[10rem_1fr] items-center border-b border-line last:border-b-0"
                >
                  <div className="px-4 py-3">
                    <Plate regNo={v.regNo} size="sm" />
                  </div>
                  <div
                    className="relative h-14"
                    style={{
                      backgroundImage:
                        'linear-gradient(to right, var(--c-line) 1px, transparent 1px)',
                      backgroundSize: `${100 / (HOURS.length - 1)}% 100%`,
                    }}
                  >
                    {v.status === 'maintenance' && (
                      <span className="absolute inset-y-2 right-2 left-1 flex items-center rounded-sm bg-wait-soft px-3 text-xs font-semibold text-wait">
                        In maintenance
                      </span>
                    )}
                    {mine.map((r) => (
                      <Block
                        key={r.id}
                        r={r}
                        left={x(Date.parse(r.trip!.scheduledStart))}
                        right={x(Date.parse(r.trip!.scheduledEnd))}
                      />
                    ))}
                    {now > open && now < close && (
                      <span
                        aria-hidden
                        className="absolute inset-y-0 w-0.5 bg-action"
                        style={{ left: `${x(now)}%` }}
                      />
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      )}
    </section>
  );
}

function Block({ r, left, right }: { r: TripRequest; left: number; right: number }) {
  const label = `${formatTime(r.trip!.scheduledStart)} to ${formatTime(r.trip!.scheduledEnd)}, ${r.requester.name}, ${splitPlace(r.pickup).name} to ${splitPlace(r.drop).name}, driver ${r.trip!.driver.name}`;
  return (
    <Link
      to={`/requests/${r.id}`}
      title={label}
      aria-label={label}
      className={`absolute inset-y-2 flex flex-col justify-center overflow-hidden rounded-sm px-2 pt-0.5 text-xs leading-tight whitespace-nowrap hover:z-[1] hover:outline-2 hover:outline-route ${
        r.status === 'completed' ? 'bg-sunken text-fg-2' : 'bg-route-soft text-fg'
      }`}
      style={{ left: `${left}%`, width: `${Math.max(right - left, 2)}%` }}
    >
      <span className="truncate font-bold">{r.requester.name}</span>
      <span className="truncate">{splitPlace(r.drop).name}</span>
    </Link>
  );
}
