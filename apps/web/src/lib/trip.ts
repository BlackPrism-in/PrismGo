import type { Place, RequestStatus, TripRequest } from './types';

/** What each status means to the person looking at it. Same words in the mobile app. */
export const STATUS: Record<
  RequestStatus,
  { label: string; tone: 'route' | 'wait' | 'bad' | 'plain' | 'action' }
> = {
  draft: { label: 'Draft', tone: 'plain' },
  pending_approval: { label: 'Waiting for approval', tone: 'wait' },
  approved: { label: 'Waiting for a vehicle', tone: 'wait' },
  assigned: { label: 'Vehicle booked', tone: 'route' },
  in_progress: { label: 'On the way', tone: 'route' },
  completed: { label: 'Completed', tone: 'plain' },
  rejected: { label: 'Not approved', tone: 'bad' },
  cancelled: { label: 'Cancelled', tone: 'plain' },
};

/** The stops every trip passes, in order. */
export const STOPS = ['Requested', 'Approved', 'Vehicle', 'On the way', 'Done'] as const;

/** Index of the last stop reached, or -1 for a draft and trips that ended early. */
export function stopReached(status: RequestStatus): number {
  return (
    { pending_approval: 0, approved: 1, assigned: 2, in_progress: 3, completed: 4 }[
      status as string
    ] ?? -1
  );
}

export const OPEN: ReadonlySet<RequestStatus> = new Set([
  'draft',
  'pending_approval',
  'approved',
  'assigned',
  'in_progress',
]);

const TWO_HOURS = 2 * 60 * 60 * 1000;

/** When the booking window closes: return time, booked end, or two hours after pickup. */
export function endsAt(r: Pick<TripRequest, 'startAt' | 'returnAt' | 'trip'>): string {
  return (
    r.trip?.scheduledEnd ?? r.returnAt ?? new Date(Date.parse(r.startAt) + TWO_HOURS).toISOString()
  );
}

/** Still open, but its time has gone by without the trip starting. */
export function hasLapsed(r: TripRequest, now = Date.now()): boolean {
  return r.status !== 'in_progress' && OPEN.has(r.status) && Date.parse(endsAt(r)) < now;
}

/** Splits a person's trips into what is next, what went stale and what is over. */
export function sortTrips(list: TripRequest[], now = Date.now()) {
  const soonest = (a: TripRequest, b: TripRequest) => Date.parse(a.startAt) - Date.parse(b.startAt);
  const open = list.filter((r) => OPEN.has(r.status));
  return {
    // A trip on the road always comes first.
    upcoming: open
      .filter((r) => !hasLapsed(r, now))
      .sort(
        (a, b) =>
          Number(b.status === 'in_progress') - Number(a.status === 'in_progress') || soonest(a, b),
      ),
    lapsed: open.filter((r) => hasLapsed(r, now)).sort(soonest),
    past: list.filter((r) => !OPEN.has(r.status)),
  };
}

/** "City Centre, Siliguri, West Bengal" → name and the rest. */
export function splitPlace(p: Place): { name: string; area: string } {
  const [name = '', ...rest] = p.address.split(', ');
  return { name, area: rest.join(', ') };
}

export const people = (n: number) => `${n} ${n === 1 ? 'person' : 'people'}`;

/** "WB74BS4165" → "WB 74 BS 4165", as painted on the plate. Other formats stay as they are. */
export function plateText(regNo: string): string {
  const m = /^([A-Z]{2})(\d{1,2})([A-Z]{0,3})(\d{4})$/.exec(regNo);
  return m ? m.slice(1).filter(Boolean).join(' ') : regNo;
}
