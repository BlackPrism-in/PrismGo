import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { AssignPanel } from '../components/AssignPanel';
import { DayPlan } from '../components/DayPlan';
import { TripList } from '../components/TripList';
import {
  Button,
  EmptyState,
  ErrorBanner,
  Modal,
  PageHeader,
  SectionTitle,
  Skeleton,
  Tabs,
} from '../components/ui';
import { formatDay, formatTime } from '../lib/format';
import { useRequests } from '../lib/queries';
import { people, sortTrips, splitPlace } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { useMedia } from '../lib/use-media';

type Tab = 'assign' | 'plan' | 'road' | 'booked' | 'hod';

/** The transport desk's workspace: queue on the left, the decision on the right. */
export function DispatchPage() {
  const [params, setParams] = useSearchParams();
  const tab = (params.get('view') as Tab | null) ?? 'assign';
  const toAssign = useRequests('scope=all&status=approved');
  const booked = useRequests('scope=all&status=assigned');
  const waiting = useRequests('scope=all&status=pending_approval');
  const onRoad = useRequests('scope=all&status=in_progress');
  const [changing, setChanging] = useState<TripRequest | null>(null);
  const queue = toAssign.data && sortTrips(toAssign.data);
  const bookedGroups = booked.data && sortTrips(booked.data);

  return (
    <>
      <PageHeader title="Dispatch" />
      <Tabs<Tab>
        label="Dispatch views"
        value={tab}
        onChange={(view) => setParams(view === 'assign' ? {} : { view }, { replace: true })}
        tabs={[
          { id: 'assign', label: 'Needs a vehicle', count: queue?.upcoming.length },
          { id: 'plan', label: 'Day plan' },
          { id: 'road', label: 'On the road', count: onRoad.data?.length },
          { id: 'booked', label: 'Booked', count: bookedGroups?.upcoming.length },
          { id: 'hod', label: 'With HODs', count: waiting.data?.length },
        ]}
      />
      <ErrorBanner error={toAssign.error ?? booked.error ?? waiting.error ?? onRoad.error} />

      {tab === 'assign' && (
        <AssignQueue
          queue={queue}
          selectedId={params.get('trip')}
          onSelect={(id) => setParams(id ? { trip: id } : {}, { replace: true })}
        />
      )}
      {tab === 'plan' && <DayPlan />}
      {tab === 'road' && (
        <TripList
          trips={onRoad.data}
          showRequester
          showStatus={false}
          empty="No vehicles are out. A trip moves here when its GPS leaves the pickup."
        />
      )}
      {tab === 'booked' && (
        <>
          <TripList
            trips={bookedGroups?.upcoming}
            showRequester
            showStatus={false}
            empty="No booked trips waiting to start."
            extra={(r) =>
              r.actions.includes('reassign') && (
                <Button variant="secondary" onClick={() => setChanging(r)}>
                  Change
                </Button>
              )
            }
          />
          <Lapsed trips={bookedGroups?.lapsed} />
        </>
      )}
      {tab === 'hod' && (
        <TripList
          trips={
            waiting.data && [...sortTrips(waiting.data).upcoming, ...sortTrips(waiting.data).lapsed]
          }
          showRequester
          showStatus={false}
          empty="No requests are waiting for an HOD."
        />
      )}
      <Modal
        open={changing !== null}
        kind="sheet"
        title="Change vehicle or driver"
        onClose={() => setChanging(null)}
      >
        {changing && (
          <AssignPanel
            key={changing.id}
            request={changing}
            onDone={() => setChanging(null)}
            onCancel={() => setChanging(null)}
          />
        )}
      </Modal>
    </>
  );
}

function Lapsed({ trips }: { trips: TripRequest[] | undefined }) {
  if (!trips?.length) return null;
  return (
    <section className="mt-10">
      <SectionTitle count={trips.length}>Pickup time has passed</SectionTitle>
      <p className="-mt-2 mb-3 text-fg-2">
        These never started. Open one to cancel it, or to start it if it did run.
      </p>
      <TripList trips={trips} showRequester showStatus={false} empty="" />
    </section>
  );
}

function AssignQueue({
  queue,
  selectedId,
  onSelect,
}: {
  queue: ReturnType<typeof sortTrips> | undefined;
  selectedId: string | null;
  onSelect: (id: string | null) => void;
}) {
  const wide = useMedia('(min-width: 1024px)');
  if (!queue) return <Skeleton rows={4} />;
  const { upcoming, lapsed } = queue;
  const picked = [...upcoming, ...lapsed].find((r) => r.id === selectedId);
  // Wide screens always have the next trip open, so the desk can work straight down the queue.
  const current = picked ?? (wide ? upcoming[0] : undefined);

  const panel = current && (
    <AssignPanel
      key={current.id}
      request={current}
      onDone={() => onSelect(null)}
      onCancel={wide ? undefined : () => onSelect(null)}
    />
  );

  return (
    <>
      {upcoming.length === 0 ? (
        <>
          <EmptyState>
            Every approved trip has a vehicle. New ones appear here as soon as an HOD approves.
          </EmptyState>
          <Lapsed trips={lapsed} />
        </>
      ) : (
        <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1fr)_27rem]">
          <div>
            <ul className="arrive divide-y divide-line overflow-hidden rounded-lg border border-line bg-surface">
              {upcoming.map((r) => {
                const active = wide && current?.id === r.id;
                return (
                  <li key={r.id}>
                    <button
                      type="button"
                      aria-current={active || undefined}
                      onClick={() => onSelect(r.id)}
                      className={`flex w-full items-center gap-5 px-4 py-4 text-left transition-[background-color,box-shadow] duration-200 sm:px-5 ${
                        active
                          ? 'bg-route-soft shadow-[inset_4px_0_0_var(--c-action)]'
                          : 'hover:bg-sunken'
                      }`}
                    >
                      <span className="w-20 shrink-0">
                        <span className="block font-bold">{formatTime(r.startAt)}</span>
                        <span className="block text-xs text-fg-2">{formatDay(r.startAt)}</span>
                      </span>
                      <span className="min-w-0 flex-1">
                        <span className="block font-semibold">
                          {splitPlace(r.pickup).name} to {splitPlace(r.drop).name}
                        </span>
                        <span className="block text-xs text-fg-2 sm:truncate">
                          {r.requester.name}, {people(r.passengers)}, {r.purpose}
                        </span>
                      </span>
                      {!wide && <span className="font-semibold text-route">Assign</span>}
                    </button>
                  </li>
                );
              })}
            </ul>
            <Lapsed trips={lapsed} />
          </div>
          {wide && panel && (
            <section
              aria-label="Assign a vehicle"
              className="sticky top-6 max-h-[calc(100dvh-13rem)] overflow-y-auto rounded-lg border border-line bg-surface p-5 pb-0"
            >
              {panel}
            </section>
          )}
        </div>
      )}
      {!wide && (
        <Modal
          open={!!current}
          kind="sheet"
          title="Assign a vehicle"
          onClose={() => onSelect(null)}
        >
          {panel}
        </Modal>
      )}
    </>
  );
}
