import { TripList } from '../../components/TripList';
import { ButtonLink, ErrorBanner, PageHeader, SectionTitle } from '../../components/ui';
import { useRequests } from '../../lib/queries';
import { sortTrips } from '../../lib/trip';

export function RequestsPage() {
  const { data, error } = useRequests('scope=mine');
  const groups = data && sortTrips(data);

  return (
    <>
      <PageHeader
        title="My trips"
        action={
          <ButtonLink to="/requests/new" className="md:hidden">
            Request a vehicle
          </ButtonLink>
        }
      />
      <ErrorBanner error={error} />
      {!error && (
        <section>
          <SectionTitle>Coming up</SectionTitle>
          <TripList
            trips={groups?.upcoming}
            empty="Nothing booked."
            emptyAction={<ButtonLink to="/requests/new">Request a vehicle</ButtonLink>}
          />
        </section>
      )}
      {!!groups?.lapsed.length && (
        <section className="mt-10">
          <SectionTitle>Didn't run</SectionTitle>
          <p className="-mt-2 mb-3 text-fg-2">
            The pickup time passed before these started. Open one to cancel it.
          </p>
          <TripList trips={groups.lapsed} showStatus={false} empty="" />
        </section>
      )}
      {!!groups?.past.length && (
        <section className="mt-10">
          <SectionTitle>Past</SectionTitle>
          <TripList
            trips={groups.past}
            empty=""
            extra={(r) => (
              <ButtonLink variant="quiet" to={`/requests/new?again=${r.id}`}>
                Request again
              </ButtonLink>
            )}
          />
        </section>
      )}
    </>
  );
}
