import { useState } from 'react';
import { Popup } from 'react-leaflet';
import { Link } from 'react-router';
import { BaseMap, FitBounds, FlyTo, GlidingMarker } from '../../components/map/BaseMap';
import { vehicleIcon, type VehicleState } from '../../components/map/icons';
import { Plate } from '../../components/Plate';
import {
  Badge,
  ButtonLink,
  EmptyState,
  ErrorBanner,
  PageHeader,
  Skeleton,
} from '../../components/ui';
import { formatDay, formatTime, timeAgo } from '../../lib/format';
import { useLiveVehicles } from '../../lib/queries';
import type { LiveVehicle } from '../../lib/types';

function stateOf(v: LiveVehicle): VehicleState {
  if (v.stale) return 'stale';
  return v.trip?.status === 'in_progress' ? 'on_trip' : 'idle';
}

/** A booking from an earlier day that never started isn't what the vehicle is doing now. */
function currentOnly(v: LiveVehicle): LiveVehicle {
  const old =
    v.trip?.status === 'scheduled' &&
    new Date(v.trip.scheduledStart).getTime() < Date.now() - 12 * 3_600_000;
  return old ? { ...v, trip: undefined } : v;
}

const STATE = {
  on_trip: { text: 'On a trip', tone: 'action', rank: 0 },
  idle: { text: 'Free', tone: 'route', rank: 1 },
  stale: { text: 'No recent GPS', tone: 'plain', rank: 2 },
} as const;

export function LiveMapPage() {
  const { data, error, isLoading } = useLiveVehicles();
  const [focus, setFocus] = useState<{ id: string; at: [number, number] } | null>(null);
  const vehicles = (data ?? [])
    .map(currentOnly)
    .sort((a, b) => STATE[stateOf(a)].rank - STATE[stateOf(b)].rank);
  const located = vehicles.filter((v) => v.position);
  const onTrip = vehicles.filter((v) => stateOf(v) === 'on_trip').length;
  const fresh = vehicles.filter((v) => !v.stale).length;

  return (
    <>
      <PageHeader
        title="Live map"
        description={
          data &&
          `${onTrip} on a trip. ${fresh} of ${data.length} vehicles are sending their position.`
        }
      />
      <ErrorBanner error={error} />
      {data?.length === 0 ? (
        <EmptyState action={<ButtonLink to="/admin/vehicles">Add a vehicle</ButtonLink>}>
          Vehicles show here once they are added and their GPS tracker is linked.
        </EmptyState>
      ) : (
        <div className="flex flex-col-reverse gap-5 lg:grid lg:grid-cols-[21rem_minmax(0,1fr)]">
          <div className="lg:max-h-[calc(100dvh-11rem)] lg:overflow-y-auto">
            {isLoading && <Skeleton rows={4} />}
            {vehicles.length > 0 && (
              <ul className="arrive divide-y divide-line overflow-hidden rounded-lg border border-line bg-surface">
                {vehicles.map((v) => {
                  const state = STATE[stateOf(v)];
                  return (
                    <li
                      key={v.id}
                      className={`relative p-4 transition-colors ${focus?.id === v.id ? 'bg-route-soft' : v.position ? 'hover:bg-sunken' : ''}`}
                    >
                      <div className="flex items-center justify-between gap-2">
                        <button
                          type="button"
                          disabled={!v.position}
                          aria-label={`Show ${v.regNo} on the map`}
                          onClick={() =>
                            v.position &&
                            setFocus({ id: v.id, at: [v.position.lat, v.position.lng] })
                          }
                          className="after:absolute after:inset-0 after:content-[''] disabled:cursor-default"
                        >
                          <Plate regNo={v.regNo} size="sm" />
                        </button>
                        <Badge tone={state.tone}>{state.text}</Badge>
                      </div>
                      {v.trip && (
                        <div className="mt-2">
                          <Link
                            to={`/requests/${v.trip.requestId}`}
                            className="relative z-[1] font-semibold text-route underline underline-offset-4"
                          >
                            {v.trip.requesterName}
                          </Link>
                          <div className="text-xs text-fg-2">
                            {v.trip.status === 'in_progress'
                              ? `To ${v.trip.dropAddress}`
                              : `Pickup ${formatDay(v.trip.scheduledStart)}, ${formatTime(v.trip.scheduledStart)} at ${v.trip.pickupAddress}`}
                            {v.trip.etaMinutes != null && `, about ${v.trip.etaMinutes} min`}
                          </div>
                        </div>
                      )}
                      <div className="mt-1.5 text-xs text-fg-3">
                        {v.position
                          ? `Position from ${timeAgo(v.position.recordedAt)}`
                          : v.gpsDeviceId
                            ? 'Tracker linked, no position yet'
                            : 'No tracker linked'}
                      </div>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>
          <BaseMap className="h-[56dvh] rounded-[1.25rem] border border-line lg:h-[calc(100dvh-11rem)]">
            <FitBounds
              points={located.map((v) => [v.position!.lat, v.position!.lng])}
              fitKey={located
                .map((v) => v.id)
                .sort()
                .join(',')}
            />
            <FlyTo to={focus?.at ?? null} />
            {located.map((v) => (
              <GlidingMarker
                key={v.id}
                position={[v.position!.lat, v.position!.lng]}
                icon={vehicleIcon(stateOf(v), v.position!.heading, v.regNo)}
              >
                <Popup>
                  <strong>{v.regNo}</strong>
                  {v.trip && (
                    <>
                      <br />
                      <Link to={`/requests/${v.trip.requestId}`}>{v.trip.requesterName}</Link>
                    </>
                  )}
                  <br />
                  {v.position!.speedKmh ?? 0} km/h, {timeAgo(v.position!.recordedAt)}
                </Popup>
              </GlidingMarker>
            ))}
          </BaseMap>
        </div>
      )}
    </>
  );
}
