import { Marker, Polyline, Popup } from 'react-leaflet';
import { formatTime, timeAgo } from '../../lib/format';
import { useTrack } from '../../lib/queries';
import { BaseMap, FitBounds, GlidingMarker } from './BaseMap';
import { routeColors, stopIcon, vehicleIcon } from './icons';

/** Pickup, drop, driven path and the live vehicle for one trip. */
export function TripMap({ tripId }: { tripId: string }) {
  const { data: track, error } = useTrack(tripId);
  if (error) return <p className="text-fg-2">The map can't load: {(error as Error).message}</p>;
  if (!track) return <div className="h-80 animate-pulse rounded-lg bg-sunken" />;

  const pickup: [number, number] = [track.pickup.lat, track.pickup.lng];
  const drop: [number, number] = [track.drop.lat, track.drop.lng];
  const path = track.points.map((p) => [p.lat, p.lng] as [number, number]);
  const vehicle = track.position
    ? ([track.position.lat, track.position.lng] as [number, number])
    : null;
  const live = track.status === 'scheduled' || track.status === 'in_progress';
  const fitPoints = [pickup, drop, ...(vehicle ? [vehicle] : [])];

  return (
    <div className="space-y-2">
      {live && (
        <p>
          {track.position ? (
            <>
              <span className="text-lg font-bold">
                {track.etaMinutes != null
                  ? `About ${track.etaMinutes} min to ${track.etaTo}`
                  : 'Live position'}
              </span>
              <span className="block text-xs text-fg-3">
                Updated {timeAgo(track.position.recordedAt)}. Times are estimates.
              </span>
            </>
          ) : (
            <span className="text-fg-2">
              The vehicle shows here as soon as its GPS sends a position.
            </span>
          )}
        </p>
      )}
      <BaseMap className="h-96 rounded-lg">
        <FitBounds points={fitPoints} fitKey={`${tripId}-${!!vehicle}`} />
        <Polyline
          positions={[pickup, drop]}
          pathOptions={{ color: routeColors.planned, weight: 2, dashArray: '6 6' }}
        />
        {path.length > 1 && (
          <Polyline positions={path} pathOptions={{ color: routeColors.driven, weight: 5 }} />
        )}
        <Marker position={pickup} icon={stopIcon('pickup')}>
          <Popup>Pickup</Popup>
        </Marker>
        <Marker position={drop} icon={stopIcon('drop')}>
          <Popup>Drop</Popup>
        </Marker>
        {vehicle && live && (
          <GlidingMarker
            position={vehicle}
            icon={vehicleIcon(
              track.status === 'in_progress' ? 'on_trip' : 'idle',
              track.position?.heading,
              track.vehicleRegNo,
            )}
          >
            <Popup>
              {track.vehicleRegNo}, {track.position?.speedKmh ?? 0} km/h at{' '}
              {formatTime(track.position!.recordedAt)}
            </Popup>
          </GlidingMarker>
        )}
      </BaseMap>
      <p className="text-xs text-fg-3">
        Solid line: driven so far. Dashed line: straight from pickup to drop.
      </p>
    </div>
  );
}
