import { formatDay, formatTime } from '../lib/format';
import { useRequestAction } from '../lib/queries';
import { people } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { Link } from 'react-router';
import { RouteLine } from './Route';
import { Badge, Button, ErrorBanner } from './ui';
import { toast } from '../lib/toast';

/** Everything an HOD needs to decide, and the decision itself, without leaving the list. */
export function ApprovalCard({
  request: r,
  lapsed = false,
  onDecline,
}: {
  request: TripRequest;
  lapsed?: boolean;
  onDecline: (r: TripRequest) => void;
}) {
  const action = useRequestAction();
  // A promise, not mutate()'s onSuccess: the card leaves the list before that would run.
  const approve = () =>
    action.mutateAsync({ path: `/requests/${r.id}/approve`, body: {} }).then(
      () =>
        toast(`Approved ${r.requester.name}'s trip`, { to: `/requests/${r.id}`, label: 'View' }),
      () => undefined, // shown by the banner
    );

  return (
    <li className="flex flex-col gap-4 rounded-lg border border-line bg-surface p-4 sm:p-5">
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <Link to={`/requests/${r.id}`} className="font-bold underline-offset-4 hover:underline">
            {r.requester.name}
          </Link>
          <p className="text-fg-2">{r.purpose}</p>
        </div>
        <div className="shrink-0 text-right">
          <div className="font-bold">{formatTime(r.startAt)}</div>
          <div className="text-xs text-fg-3">{formatDay(r.startAt)}</div>
        </div>
      </div>
      <RouteLine pickup={r.pickup} drop={r.drop} />
      <p className="text-xs text-fg-3">
        {people(r.passengers)},{' '}
        {r.returnAt
          ? `back by ${formatTime(r.returnAt)}${formatDay(r.returnAt) === formatDay(r.startAt) ? '' : ` on ${formatDay(r.returnAt)}`}`
          : 'one way'}
        {r.notes && <span className="mt-1 block text-fg-2">{r.notes}</span>}
      </p>
      {lapsed && (
        <div>
          <Badge tone="wait">Pickup time has passed</Badge>
        </div>
      )}
      <ErrorBanner error={action.error} />
      <div className="mt-auto flex gap-2">
        <Button className="flex-1" disabled={action.isPending} onClick={() => void approve()}>
          {action.isPending ? 'Approving…' : 'Approve'}
        </Button>
        <Button
          variant="secondary"
          className="flex-1"
          disabled={action.isPending}
          onClick={() => onDecline(r)}
        >
          Decline
        </Button>
      </div>
    </li>
  );
}
