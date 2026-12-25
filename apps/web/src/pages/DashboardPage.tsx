import { Plus } from 'lucide-react';
import { useState } from 'react';
import { Link } from 'react-router';
import { canRequest, hasRole, MASTER_DATA_ROLES, useMe } from '../auth/auth-context';
import { ApprovalCard } from '../components/ApprovalCard';
import { DayRail } from '../components/DayRail';
import { DecisionDialog } from '../components/DecisionDialog';
import { TripList } from '../components/TripList';
import { TripTicket } from '../components/TripTicket';
import { ButtonLink, EmptyState, ErrorBanner, SectionTitle, Skeleton } from '../components/ui';
import { formatDay } from '../lib/format';
import { useRequests } from '../lib/queries';
import { sortTrips } from '../lib/trip';
import type { TripRequest } from '../lib/types';

const moreLink = 'mt-3 inline-block font-semibold text-route underline underline-offset-4';

/** Each role's next job, first. People with two roles see both, most urgent on top. */
export function DashboardPage() {
  const me = useMe();
  const isManager = hasRole(me, ...MASTER_DATA_ROLES);
  const isHod = hasRole(me, 'hod');
  const requests = canRequest(me);
  const [today] = useState(() =>
    new Date().toLocaleDateString('en-IN', {
      timeZone: 'Asia/Kolkata',
      weekday: 'long',
      day: 'numeric',
      month: 'long',
    }),
  );

  return (
    <>
      <header className="mb-8 rounded-[1.25rem] bg-sign px-5 pt-6 pb-5 text-on-sign sm:px-8 sm:pt-8">
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <h1 className="text-2xl font-extrabold tracking-tight sm:text-3xl">
              Hello, {me.name.split(' ')[0]}
            </h1>
            <p className="mt-1 text-base text-on-sign-2">{today}</p>
          </div>
          {requests && (
            <ButtonLink to="/requests/new" size="lg" className="md:hidden">
              <Plus aria-hidden size={18} />
              Request a vehicle
            </ButtonLink>
          )}
        </div>
        <TodayRail scope={isManager ? 'all' : isHod ? 'approvals' : 'mine'} />
      </header>
      <div className="space-y-10">
        {isHod && <ToApprove />}
        {isManager && <TransportToday />}
        {requests && <MyTrips />}
        {isHod && <EarlierTrips />}
      </div>
    </>
  );
}

const ON_RAIL = new Set(['approved', 'assigned', 'in_progress', 'completed']);

/** Today's pickups on the day's line: your own, or everyone's for HODs and the transport desk. */
function TodayRail({ scope }: { scope: 'all' | 'approvals' | 'mine' }) {
  const { data } = useRequests(`scope=${scope}`);
  const trips = (data ?? []).filter(
    (r) => ON_RAIL.has(r.status) && formatDay(r.startAt) === 'Today',
  );
  return <DayRail trips={trips} />;
}

function ToApprove() {
  const { data, error } = useRequests('scope=approvals&status=pending_approval');
  const [declining, setDeclining] = useState<TripRequest | null>(null);
  if (error) return <ErrorBanner error={error} />;
  if (!data) return <Skeleton rows={1} className="h-48" />;
  const { upcoming } = sortTrips(data);
  if (upcoming.length === 0)
    return (
      <section>
        <SectionTitle>Waiting for your approval</SectionTitle>
        <EmptyState>You're all caught up. New requests appear here on their own.</EmptyState>
      </section>
    );
  return (
    <section>
      <SectionTitle count={upcoming.length}>Waiting for your approval</SectionTitle>
      <ul className="arrive grid gap-4 lg:grid-cols-2">
        {upcoming.slice(0, 4).map((r) => (
          <ApprovalCard key={r.id} request={r} onDecline={setDeclining} />
        ))}
      </ul>
      {upcoming.length > 4 && (
        <Link to="/approvals" className={moreLink}>
          See all {upcoming.length}
        </Link>
      )}
      <DecisionDialog request={declining} decision="reject" onClose={() => setDeclining(null)} />
    </section>
  );
}

function TransportToday() {
  const toAssign = useRequests('scope=all&status=approved');
  const booked = useRequests('scope=all&status=assigned');
  const driving = useRequests('scope=all&status=in_progress');
  const waiting = toAssign.data && sortTrips(toAssign.data).upcoming;
  const today =
    booked.data && sortTrips(booked.data).upcoming.filter((r) => formatDay(r.startAt) === 'Today');
  return (
    <>
      <ErrorBanner error={toAssign.error ?? booked.error ?? driving.error} />
      <section>
        <SectionTitle count={waiting?.length}>Needs a vehicle</SectionTitle>
        <TripList
          trips={waiting?.slice(0, 5)}
          showRequester
          showStatus={false}
          empty="Every approved trip has a vehicle."
          extra={(r) => (
            <ButtonLink variant="secondary" to={`/dispatch?trip=${r.id}`}>
              Assign
            </ButtonLink>
          )}
        />
        {waiting && waiting.length > 5 && (
          <Link to="/dispatch" className={moreLink}>
            See all {waiting.length}
          </Link>
        )}
      </section>
      {!!driving.data?.length && (
        <section>
          <SectionTitle count={driving.data.length}>On the road now</SectionTitle>
          <TripList trips={driving.data} showRequester showStatus={false} empty="" />
          <Link to="/live" className={moreLink}>
            Open the live map
          </Link>
        </section>
      )}
      <section>
        <SectionTitle count={today?.length}>Leaving later today</SectionTitle>
        <TripList
          trips={today}
          showRequester
          showStatus={false}
          empty="No more pickups booked for today."
        />
      </section>
    </>
  );
}

/** Trips an HOD asked for before they became one, until they're over. */
function EarlierTrips() {
  const { data } = useRequests('scope=mine');
  const trips = sortTrips(data ?? []).upcoming.filter((r) => r.status !== 'draft');
  if (trips.length === 0) return null;
  return (
    <section>
      <SectionTitle>Your own trips</SectionTitle>
      <TripList trips={trips} empty="" />
    </section>
  );
}

function MyTrips() {
  const { data, error } = useRequests('scope=mine');
  if (error) return <ErrorBanner error={error} />;
  if (!data) return <Skeleton rows={1} className="h-72" />;
  const { upcoming, lapsed } = sortTrips(data);
  const [next, ...later] = upcoming;
  return (
    <section>
      <SectionTitle>Your next trip</SectionTitle>
      {next ? (
        <TripTicket request={next} />
      ) : (
        <EmptyState action={<ButtonLink to="/requests/new">Request a vehicle</ButtonLink>}>
          Nothing booked. Say where and when, and an HOD will approve it.
        </EmptyState>
      )}
      {later.length > 0 && (
        <div className="mt-8">
          <SectionTitle>After that</SectionTitle>
          <TripList trips={later.slice(0, 5)} empty="" />
        </div>
      )}
      {lapsed.length > 0 && (
        <p className="mt-5 rounded-md bg-wait-soft px-4 pt-3 pb-2.5 text-wait">
          {lapsed.length === 1
            ? "1 request passed its pickup time and didn't run."
            : `${lapsed.length} requests passed their pickup time and didn't run.`}{' '}
          <Link to="/requests" className="font-semibold underline underline-offset-4">
            Review {lapsed.length === 1 ? 'it' : 'them'}
          </Link>
        </p>
      )}
    </section>
  );
}
