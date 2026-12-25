import { formatIndianMobile } from '@prismgo/shared';
import { Phone } from 'lucide-react';
import { useState } from 'react';
import { useParams } from 'react-router';
import { canRequest, useMe } from '../../auth/auth-context';
import { AssignPanel } from '../../components/AssignPanel';
import { DecisionDialog, type Decision } from '../../components/DecisionDialog';
import { nextStep } from '../../components/NextStep';
import { Plate } from '../../components/Plate';
import { RouteLine, TripProgress } from '../../components/Route';
import { TripMap } from '../../components/map/TripMap';
import { Timeline } from '../../components/Timeline';
import {
  Button,
  ButtonLink,
  ErrorBanner,
  Modal,
  SectionTitle,
  Skeleton,
} from '../../components/ui';
import { toast } from '../../lib/toast';
import { formatDateTime, formatDay, formatTime } from '../../lib/format';
import { useRequest, useRequestAction } from '../../lib/queries';
import { people } from '../../lib/trip';

const panel = 'rounded-lg border border-line bg-surface p-5 sm:p-6';

export function RequestDetailPage() {
  const { id = '' } = useParams();
  const me = useMe();
  const { data: r, error, isLoading } = useRequest(id);
  const action = useRequestAction();
  const [decision, setDecision] = useState<Decision | null>(null);
  const [assigning, setAssigning] = useState(false);

  if (isLoading) return <Skeleton rows={2} className="h-56" />;
  if (!r) return <ErrorBanner error={error ?? new Error('Request not found')} />;
  const can = (a: string) => r.actions.includes(a);
  const run = (path: string, done: string) =>
    action.mutate(
      { path, body: path.endsWith('/approve') ? {} : undefined },
      { onSuccess: () => toast(done) },
    );
  const over = ['completed', 'rejected', 'cancelled'].includes(r.status);

  return (
    <div className="space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-x-6 gap-y-4">
        <div>
          <h1 className="text-xl font-bold sm:text-2xl">
            {formatDay(r.startAt)}, {formatTime(r.startAt)}
          </h1>
          <p className="mt-1 text-fg-2">
            {r.requester.name}, request {r.code}
          </p>
        </div>
        <div className="flex flex-wrap gap-2">
          {can('approve') && (
            <Button
              disabled={action.isPending}
              onClick={() =>
                run(`/requests/${r.id}/approve`, `Approved ${r.requester.name}'s trip`)
              }
            >
              Approve
            </Button>
          )}
          {can('approve') && (
            <Button variant="quiet" onClick={() => setDecision('approve')}>
              Approve with a note
            </Button>
          )}
          {can('reject') && (
            <Button variant="secondary" onClick={() => setDecision('reject')}>
              Decline
            </Button>
          )}
          {can('assign') && <Button onClick={() => setAssigning(true)}>Assign a vehicle</Button>}
          {can('submit') && (
            <Button
              disabled={action.isPending}
              onClick={() => run(`/requests/${r.id}/submit`, 'Request sent')}
            >
              Send request
            </Button>
          )}
          {can('end') && (
            <Button
              disabled={action.isPending}
              onClick={() => run(`/trips/${r.trip!.id}/end`, 'Trip ended')}
            >
              End trip
            </Button>
          )}
          {can('start') && (
            <Button
              variant="secondary"
              disabled={action.isPending}
              onClick={() => run(`/trips/${r.trip!.id}/start`, 'Trip started')}
            >
              Start trip now
            </Button>
          )}
          {can('reassign') && (
            <Button variant="secondary" onClick={() => setAssigning(true)}>
              Change vehicle or driver
            </Button>
          )}
          {can('edit') && (
            <ButtonLink variant="secondary" to={`/requests/${r.id}/edit`}>
              Edit
            </ButtonLink>
          )}
          {over && r.requester.id === me.id && canRequest(me) && (
            <ButtonLink variant="secondary" to={`/requests/new?again=${r.id}`}>
              Request again
            </ButtonLink>
          )}
          {can('cancel') && (
            <Button variant="danger" onClick={() => setDecision('cancel')}>
              Cancel trip
            </Button>
          )}
        </div>
      </header>
      <ErrorBanner error={action.error} />

      <section className={panel} aria-label="Progress">
        <TripProgress status={r.status} />
        <p className="mt-4 text-fg-2">{nextStep(r, me.id === r.requester.id)}</p>
      </section>

      <div className="grid items-start gap-6 lg:grid-cols-[minmax(0,1fr)_20rem]">
        <div className="space-y-6">
          {r.trip && (
            <section
              aria-label="Vehicle and driver"
              className={`${panel} flex flex-wrap items-center gap-x-6 gap-y-4`}
            >
              <div>
                <Plate regNo={r.trip.vehicle.regNo} size="lg" />
                <div className="mt-1.5 text-xs text-fg-3">
                  {r.trip.vehicle.type}, {r.trip.vehicle.seats} seats
                </div>
              </div>
              <div>
                <div className="text-base font-bold">{r.trip.driver.name}</div>
                <div className="text-xs text-fg-3">{formatIndianMobile(r.trip.driver.phone)}</div>
              </div>
              <a
                href={`tel:${r.trip.driver.phone}`}
                className="inline-flex min-h-10 items-center gap-2 rounded-md border border-line-strong px-4 pt-0.5 font-semibold hover:bg-sunken sm:ml-auto"
              >
                <Phone aria-hidden size={16} />
                Call driver
              </a>
            </section>
          )}

          {r.trip && (
            <section className={panel} aria-label="Map">
              <TripMap tripId={r.trip.id} />
            </section>
          )}

          <section className={panel} aria-label="Trip">
            <RouteLine pickup={r.pickup} drop={r.drop} size="lg" />
            <dl className="mt-6 grid gap-x-6 gap-y-4 border-t border-line pt-5 sm:grid-cols-2">
              <Detail label="Pickup" value={formatDateTime(r.startAt)} />
              <Detail label="Return" value={r.returnAt ? formatDateTime(r.returnAt) : 'One way'} />
              <Detail label="Passengers" value={people(r.passengers)} />
              <Detail label="Purpose" value={r.purpose} />
              {r.trip && (
                <Detail
                  label="Vehicle booked"
                  value={`${formatDateTime(r.trip.scheduledStart)} to ${formatTime(r.trip.scheduledEnd)}`}
                />
              )}
              {r.notes && <Detail label="Notes for transport" value={r.notes} />}
            </dl>
          </section>
        </div>

        <section className={panel}>
          <SectionTitle>History</SectionTitle>
          <Timeline entries={r.timeline} />
        </section>
      </div>

      <DecisionDialog
        request={decision ? r : null}
        decision={decision ?? 'approve'}
        onClose={() => setDecision(null)}
      />
      <Modal
        open={assigning}
        kind="sheet"
        title={r.trip ? 'Change vehicle or driver' : 'Assign a vehicle'}
        onClose={() => setAssigning(false)}
      >
        <AssignPanel
          key={r.id}
          request={r}
          onDone={() => setAssigning(false)}
          onCancel={() => setAssigning(false)}
        />
      </Modal>
    </div>
  );
}

function Detail({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <dt className="text-xs text-fg-3">{label}</dt>
      <dd className="mt-0.5 font-semibold">{value}</dd>
    </div>
  );
}
