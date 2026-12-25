import { VEHICLE_STATUSES, type VehicleStatus } from '@prismgo/shared';
import { useState, type FormEvent } from 'react';
import { Plate } from '../../components/Plate';
import { toast } from '../../lib/toast';
import {
  Badge,
  Button,
  cellClass,
  DataTable,
  EmptyRow,
  ErrorBanner,
  Field,
  Modal,
  PageHeader,
  rowButtonClass,
  rowClass,
  Select,
  Skeleton,
  TextField,
  wideCell,
} from '../../components/ui';
import { sentence, statusLabel, timeAgo } from '../../lib/format';
import { useSave, useUnlinkedTrackers, useVehicles } from '../../lib/queries';
import type { UnlinkedTracker, UpdateVehicle, Vehicle } from '../../lib/types';

const STATUS_TONE = {
  available: 'route',
  on_trip: 'action',
  maintenance: 'wait',
  inactive: 'plain',
} as const;

export function VehiclesPage() {
  const { data, isLoading, error } = useVehicles();
  const [editing, setEditing] = useState<Vehicle | 'new' | null>(null);
  /** Pre-filled from a tracker the GPS vendor reports. */
  const [draft, setDraft] = useState<UnlinkedTracker | null>(null);
  const unlinked = useUnlinkedTrackers();

  return (
    <>
      <PageHeader
        title="Vehicles"
        description="Trackers link themselves when the number plate matches the GPS vendor's record."
        action={
          <Button
            onClick={() => {
              setDraft(null);
              setEditing('new');
            }}
          >
            Add vehicle
          </Button>
        }
      />
      <ErrorBanner error={error} />
      {!!unlinked.data?.length && (
        <section className="mb-8 rounded-lg bg-wait-soft p-4 sm:p-5">
          <h2 className="text-base font-bold text-wait">Trackers without a vehicle</h2>
          <p className="mb-3 max-w-prose">
            These are sending positions, but no vehicle here has the same number plate. Add the
            vehicle, or correct the plate of one below.
          </p>
          <DataTable head={['Vehicle', { wide: 'Tracker IMEI' }, { wide: 'Last seen' }, '']}>
            {unlinked.data.map((t) => (
              <tr key={t.imei}>
                <td className={cellClass}>
                  {t.vehicleNo ? <Plate regNo={t.vehicleNo} size="sm" /> : 'No plate sent'}
                </td>
                <td className={wideCell}>{t.imei}</td>
                <td className={wideCell}>{timeAgo(t.lastSeen)}</td>
                <td className={`${cellClass} text-right`}>
                  <Button
                    variant="secondary"
                    onClick={() => {
                      setDraft(t);
                      setEditing('new');
                    }}
                  >
                    Add vehicle
                  </Button>
                </td>
              </tr>
            ))}
          </DataTable>
        </section>
      )}
      {isLoading ? (
        <Skeleton rows={5} className="h-12" />
      ) : (
        <DataTable
          head={[
            'Number plate',
            { wide: 'Type' },
            { wide: 'Make and model' },
            { wide: 'Seats' },
            'GPS tracker',
            'Status',
          ]}
        >
          {!data?.length ? (
            <EmptyRow colSpan={6}>No vehicles yet. Add the first one to start booking.</EmptyRow>
          ) : (
            data.map((v) => (
              <tr key={v.id} className={rowClass}>
                <td className={cellClass}>
                  <button
                    type="button"
                    className={rowButtonClass}
                    aria-label={`Edit ${v.regNo}`}
                    onClick={() => setEditing(v)}
                  >
                    <Plate regNo={v.regNo} size="sm" />
                  </button>
                </td>
                <td className={wideCell}>{v.type}</td>
                <td className={wideCell}>{[v.make, v.model].filter(Boolean).join(' ') || '–'}</td>
                <td className={wideCell}>{v.seats}</td>
                <td className={cellClass}>
                  {v.gpsDeviceId ? 'Linked' : <span className="text-wait">Not linked</span>}
                </td>
                <td className={cellClass}>
                  <Badge tone={STATUS_TONE[v.status]}>{sentence(statusLabel(v.status))}</Badge>
                </td>
              </tr>
            ))
          )}
        </DataTable>
      )}
      <Modal
        kind="sheet"
        open={editing !== null}
        title={
          editing === 'new'
            ? 'Add vehicle'
            : `Edit ${editing === null ? '' : (editing as Vehicle).regNo}`
        }
        onClose={() => setEditing(null)}
      >
        {editing !== null && (
          <VehicleForm
            vehicle={editing === 'new' ? null : editing}
            draft={editing === 'new' ? draft : null}
            onDone={() => setEditing(null)}
          />
        )}
      </Modal>
    </>
  );
}

function VehicleForm({
  vehicle,
  draft,
  onDone,
}: {
  vehicle: Vehicle | null;
  draft: UnlinkedTracker | null;
  onDone: () => void;
}) {
  const save = useSave<UpdateVehicle, Vehicle>('vehicles', ['vehicles', 'gps']);
  const [regNo, setRegNo] = useState(vehicle?.regNo ?? draft?.vehicleNo ?? '');
  const [type, setType] = useState(vehicle?.type ?? '');
  const [make, setMake] = useState(vehicle?.make ?? '');
  const [model, setModel] = useState(vehicle?.model ?? '');
  const [seats, setSeats] = useState(String(vehicle?.seats ?? 4));
  const [gpsDeviceId, setGpsDeviceId] = useState(vehicle?.gpsDeviceId ?? draft?.imei ?? '');
  const [status, setStatus] = useState<VehicleStatus>(vehicle?.status ?? 'available');

  function submit(e: FormEvent) {
    e.preventDefault();
    const body: UpdateVehicle = {
      regNo,
      type,
      make: make || null,
      model: model || null,
      seats: Number(seats),
      gpsDeviceId: gpsDeviceId || null,
      ...(vehicle ? { status } : {}),
    };
    save.mutate(
      { id: vehicle?.id, body },
      {
        onSuccess: () => {
          toast(vehicle ? `Saved ${regNo}` : `Added ${regNo}`);
          onDone();
        },
      },
    );
  }

  return (
    <form onSubmit={submit} className="space-y-4">
      <div className="grid grid-cols-2 gap-4">
        <TextField
          label="Number plate"
          value={regNo}
          onChange={(e) => setRegNo(e.target.value)}
          placeholder="WB74BS4165"
          required
        />
        <TextField
          label="Type"
          value={type}
          onChange={(e) => setType(e.target.value)}
          placeholder="Sedan"
          required
        />
        <TextField label="Make" value={make} onChange={(e) => setMake(e.target.value)} />
        <TextField label="Model" value={model} onChange={(e) => setModel(e.target.value)} />
        <TextField
          label="Seats"
          type="number"
          min={1}
          max={60}
          value={seats}
          onChange={(e) => setSeats(e.target.value)}
          required
        />
        {vehicle && (
          <Field label="Status">
            <Select value={status} onChange={(e) => setStatus(e.target.value as VehicleStatus)}>
              {VEHICLE_STATUSES.map((s) => (
                <option key={s} value={s}>
                  {sentence(statusLabel(s))}
                </option>
              ))}
            </Select>
          </Field>
        )}
      </div>
      <TextField
        label="GPS tracker IMEI"
        value={gpsDeviceId}
        onChange={(e) => setGpsDeviceId(e.target.value)}
        hint="Leave empty. It fills in when the plate matches the GPS vendor's record."
      />
      <ErrorBanner error={save.error} />
      <div className="flex justify-end gap-2">
        <Button variant="secondary" onClick={onDone}>
          Cancel
        </Button>
        <Button type="submit" disabled={save.isPending || !regNo || !type}>
          {save.isPending ? 'Saving…' : 'Save'}
        </Button>
      </div>
    </form>
  );
}
