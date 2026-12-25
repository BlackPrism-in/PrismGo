import { Check } from 'lucide-react';
import { useState, type FormEvent } from 'react';
import { Link } from 'react-router';
import { formatDay, formatTime } from '../lib/format';
import { useAvailability, useRequestAction } from '../lib/queries';
import { endsAt, people } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { Plate } from './Plate';
import { RouteLine } from './Route';
import { Button, ErrorBanner, Skeleton } from './ui';
import { toast } from '../lib/toast';

/** Pick a vehicle and driver for a request, or change them. Render with key={request.id}. */
export function AssignPanel({
  request,
  onDone,
  onCancel,
}: {
  request: TripRequest;
  onDone: () => void;
  onCancel?: () => void;
}) {
  const reassign = request.trip !== null && request.trip !== undefined;
  const from = request.trip?.scheduledStart ?? request.startAt;
  const to = endsAt(request);
  const { data, isLoading, error } = useAvailability({ from, to, passengers: request.passengers });
  const action = useRequestAction();
  const [vehicleId, setVehicleId] = useState(request.trip?.vehicle.id ?? '');
  const [driverId, setDriverId] = useState(request.trip?.driver.id ?? '');
  /** The driver was filled in for them, so picking another vehicle may change it again. */
  const [suggested, setSuggested] = useState(false);

  // A trip's own booking shows as a conflict when reassigning; treat it as free.
  const ownsConflict = (c: { requestId: string } | null | undefined) => c?.requestId === request.id;

  function pickVehicle(id: string) {
    setVehicleId(id);
    // Suggest the driver who usually drives this vehicle, if free.
    const usual = data?.drivers.find(
      (d) => d.defaultVehicleId === id && (d.available || ownsConflict(d.conflict)),
    );
    if (usual && (!driverId || suggested)) {
      setDriverId(usual.id);
      setSuggested(true);
    }
  }

  function submit(e: FormEvent) {
    e.preventDefault();
    const call = reassign
      ? {
          path: `/trips/${request.trip!.id}/reassign`,
          body: {
            ...(vehicleId !== request.trip!.vehicle.id ? { vehicleId } : {}),
            ...(driverId !== request.trip!.driver.id ? { driverId } : {}),
          },
        }
      : { path: `/requests/${request.id}/assign`, body: { vehicleId, driverId } };
    // A promise, not mutate()'s onSuccess: the panel moves to the next trip before that would run.
    action.mutateAsync(call).then(
      () => {
        toast(
          reassign
            ? `Changed ${request.code}. Everyone has been told.`
            : `Vehicle booked for ${request.requester.name}`,
          { to: `/requests/${request.id}`, label: 'View' },
        );
        onDone();
      },
      () => undefined, // shown by the banner
    );
  }

  const unchanged =
    reassign && vehicleId === request.trip!.vehicle.id && driverId === request.trip!.driver.id;

  // Usable first, so the answer is at the top of a long fleet.
  const vehicles = data?.vehicles
    .map((v) => {
      const free = v.available || ownsConflict(v.conflict);
      return {
        ...v,
        usable: free && v.fits,
        note: !free
          ? `On ${v.conflict!.requestCode}`
          : !v.fits
            ? `Only ${v.seats} seats`
            : `${v.type}, ${v.seats} seats`,
      };
    })
    .sort((a, b) => Number(b.usable) - Number(a.usable));
  const drivers = data?.drivers
    .map((d) => {
      const free = d.available || ownsConflict(d.conflict);
      return {
        ...d,
        free,
        note: !free
          ? `On ${d.conflict!.requestCode}`
          : vehicleId && d.defaultVehicleId === vehicleId
            ? 'Usually drives this vehicle'
            : 'Free',
      };
    })
    .sort((a, b) => Number(b.free) - Number(a.free));

  const option = (selected: boolean, usable: boolean) =>
    `relative flex min-h-14 items-center gap-3 rounded-md border-2 px-3 py-2 transition-[background-color,border-color,scale] duration-200 ease-(--settle) has-focus-visible:outline-2 has-focus-visible:outline-route ${
      selected ? 'border-route bg-route-soft' : 'border-line bg-surface'
    } ${usable ? 'cursor-pointer hover:border-line-strong active:scale-[0.98]' : 'cursor-not-allowed bg-sunken text-fg-3'}`;

  return (
    <form onSubmit={submit} className="space-y-5">
      <div className="space-y-4">
        <div className="flex items-baseline justify-between gap-3">
          <span className="font-bold">
            {formatDay(from)}, {formatTime(from)} to {formatTime(to)}
          </span>
          <span className="text-xs text-fg-3">{people(request.passengers)}</span>
        </div>
        <RouteLine pickup={request.pickup} drop={request.drop} />
        {request.notes && <p className="text-fg-2">{request.notes}</p>}
      </div>
      <ErrorBanner error={error} />
      {isLoading && <Skeleton rows={4} className="h-13" />}
      {vehicles && drivers && (
        <>
          <fieldset>
            <legend className="mb-2 font-bold">Vehicle</legend>
            {vehicles.length === 0 && (
              <p className="text-fg-2">
                No vehicles yet.{' '}
                <Link to="/admin/vehicles" className="font-semibold text-route underline">
                  Add a vehicle
                </Link>
              </p>
            )}
            <div className="arrive space-y-2">
              {vehicles.map((v) => (
                <label key={v.id} className={option(vehicleId === v.id, v.usable)}>
                  <input
                    type="radio"
                    name="vehicle"
                    value={v.id}
                    className="sr-only"
                    checked={vehicleId === v.id}
                    disabled={!v.usable}
                    onChange={() => pickVehicle(v.id)}
                  />
                  <Chosen on={vehicleId === v.id} />
                  <span className={v.usable ? 'flex' : 'flex opacity-60'}>
                    <Plate regNo={v.regNo} />
                  </span>
                  <span className="ml-auto text-right text-xs">{v.note}</span>
                </label>
              ))}
            </div>
          </fieldset>
          <fieldset>
            <legend className="mb-2 font-bold">Driver</legend>
            {drivers.length === 0 && (
              <p className="text-fg-2">
                No drivers yet.{' '}
                <Link to="/admin/drivers" className="font-semibold text-route underline">
                  Add a driver
                </Link>{' '}
                with their WhatsApp number, then come back.
              </p>
            )}
            <div className="arrive space-y-2">
              {drivers.map((d) => (
                <label key={d.id} className={option(driverId === d.id, d.free)}>
                  <input
                    type="radio"
                    name="driver"
                    value={d.id}
                    className="sr-only"
                    checked={driverId === d.id}
                    disabled={!d.free}
                    onChange={() => {
                      setDriverId(d.id);
                      setSuggested(false);
                    }}
                  />
                  <Chosen on={driverId === d.id} />
                  <span className="font-semibold">{d.name}</span>
                  <span className="ml-auto text-right text-xs">{d.note}</span>
                </label>
              ))}
            </div>
          </fieldset>
        </>
      )}
      <ErrorBanner error={action.error} />
      <div className="sticky bottom-0 -mx-5 flex gap-2 border-t border-line bg-surface px-5 py-4">
        <Button
          type="submit"
          size="lg"
          className="flex-1"
          disabled={!vehicleId || !driverId || unchanged || action.isPending}
        >
          {action.isPending
            ? 'Saving…'
            : !vehicleId
              ? 'Choose a vehicle'
              : !driverId
                ? 'Choose a driver'
                : reassign
                  ? 'Save change'
                  : 'Book this vehicle'}
        </Button>
        {onCancel && (
          <Button variant="quiet" size="lg" onClick={onCancel}>
            Back
          </Button>
        )}
      </div>
    </form>
  );
}

/** The tick that lands on the chosen row. The row itself is the control. */
function Chosen({ on }: { on: boolean }) {
  return (
    <span
      aria-hidden
      className={`flex h-6 shrink-0 items-center justify-center overflow-hidden rounded-full bg-action text-on-action transition-[width,scale,margin] duration-300 ease-(--settle) ${
        on ? 'w-6 scale-100' : '-mr-3 w-0 scale-50'
      }`}
    >
      <Check size={15} strokeWidth={3.5} />
    </span>
  );
}
