import { useState } from 'react';
import { ApprovalCard } from '../components/ApprovalCard';
import { DecisionDialog } from '../components/DecisionDialog';
import { TripList } from '../components/TripList';
import { EmptyState, ErrorBanner, PageHeader, SectionTitle, Skeleton } from '../components/ui';
import { useRequests } from '../lib/queries';
import { sortTrips } from '../lib/trip';
import type { TripRequest } from '../lib/types';

export function ApprovalsPage() {
  const pending = useRequests('scope=approvals&status=pending_approval');
  const all = useRequests('scope=approvals');
  const decided = all.data?.filter((r) => r.status !== 'pending_approval').slice(0, 20);
  const [declining, setDeclining] = useState<TripRequest | null>(null);
  const groups = pending.data && sortTrips(pending.data);

  return (
    <>
      <PageHeader
        title="Approvals"
        description="Soonest pickup first. Any HOD can decide, and the requester hears straight away."
      />
      <ErrorBanner error={pending.error ?? all.error} />
      {!groups && !pending.error && <Skeleton rows={2} className="h-48" />}
      {groups && (
        <section>
          <SectionTitle count={groups.upcoming.length}>Waiting for you</SectionTitle>
          {groups.upcoming.length === 0 ? (
            <EmptyState>You're all caught up. New requests appear here on their own.</EmptyState>
          ) : (
            <ul className="grid gap-4 lg:grid-cols-2">
              {groups.upcoming.map((r) => (
                <ApprovalCard key={r.id} request={r} onDecline={setDeclining} />
              ))}
            </ul>
          )}
        </section>
      )}
      {!!groups?.lapsed.length && (
        <section className="mt-10">
          <SectionTitle count={groups.lapsed.length}>Pickup time has passed</SectionTitle>
          <ul className="grid gap-4 lg:grid-cols-2">
            {groups.lapsed.map((r) => (
              <ApprovalCard key={r.id} request={r} lapsed onDecline={setDeclining} />
            ))}
          </ul>
        </section>
      )}
      <section className="mt-10">
        <SectionTitle>Already decided</SectionTitle>
        <TripList trips={decided} showRequester empty="No decisions yet." />
      </section>
      <DecisionDialog request={declining} decision="reject" onClose={() => setDeclining(null)} />
    </>
  );
}
