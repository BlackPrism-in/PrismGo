import { useQueryClient } from '@tanstack/react-query';
import { ArrowDownUp } from 'lucide-react';
import { useMemo, useState, type FormEvent } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router';
import { hasRole, useMe } from '../../auth/auth-context';
import { PlaceInput } from '../../components/PlaceInput';
import {
  Button,
  ErrorBanner,
  Input,
  PageHeader,
  Skeleton,
  Suggestions,
  TextField,
} from '../../components/ui';
import { clock } from '../../lib/clock';
import { PeopleSlider, Segmented, TimeSlider } from '../../components/ui/sliders';
import { toast } from '../../lib/toast';
import { patch, post } from '../../lib/api';
import { formatDay, fromLocalInput, toLocalInput } from '../../lib/format';
import { useRequest, useRequests } from '../../lib/queries';
import type { CreateRequest, Place, TripRequest } from '../../lib/types';

const PURPOSES = ['Client meeting', 'Site visit', 'Airport or station', 'Office errand'];
const MAX_PEOPLE = 60;

/** New request (/requests/new, or ?again=<id> to repeat one) or edit (/requests/:id/edit). */
export function RequestFormPage() {
  const { id } = useParams();
  const [params] = useSearchParams();
  const again = id ? null : params.get('again');
  const source = useRequest(id ?? again ?? '');
  if ((id || again) && !source.data) {
    return source.error ? (
      <ErrorBanner error={source.error} />
    ) : (
      <Skeleton rows={3} className="h-28" />
    );
  }
  return (
    <RequestForm
      key={id ?? again ?? 'new'}
      existing={id ? source.data! : null}
      template={source.data ?? null}
    />
  );
}

function RequestForm({
  existing,
  template,
}: {
  existing: TripRequest | null;
  template: TripRequest | null;
}) {
  const navigate = useNavigate();
  const me = useMe();
  const qc = useQueryClient();
  const mine = useRequests('scope=mine');
  // Read once: today and tomorrow must not shift while someone fills in the form.
  const [days] = useState(() => {
    const now = Date.now();
    return [0, 1].map((d) =>
      toLocalInput(new Date(now + d * 86_400_000).toISOString()).slice(0, 10),
    );
  });
  const [today, tomorrow] = days as [string, string];
  const [openedAt] = useState(() => toLocalInput(new Date().toISOString()));

  const start = existing ? toLocalInput(existing.startAt) : '';
  const back = existing?.returnAt ? toLocalInput(existing.returnAt) : '';
  const [pickup, setPickup] = useState<Place | null>(template?.pickup ?? null);
  const [drop, setDrop] = useState<Place | null>(template?.drop ?? null);
  /** Changes on swap, so both fields reload their text. */
  const [swaps, setSwaps] = useState(0);
  // An hour from now, or tomorrow morning when today is nearly over.
  const [soon] = useState(() => {
    const local = toLocalInput(
      new Date(Math.ceil((Date.now() + 3_600_000) / 900_000) * 900_000).toISOString(),
    );
    return local.slice(0, 10) === today
      ? { date: today, time: local.slice(11, 16) }
      : { date: tomorrow, time: '09:00' };
  });
  const [date, setDate] = useState(start ? start.slice(0, 10) : soon.date);
  const [time, setTime] = useState(start ? start.slice(11, 16) : soon.time);
  const [roundTrip, setRoundTrip] = useState(!!back);
  /** Empty means "same day as pickup". */
  const [backDate, setBackDate] = useState(back.slice(0, 10));
  const [backTime, setBackTime] = useState(back.slice(11));
  const [passengers, setPassengers] = useState(template?.passengers ?? 1);
  const [purpose, setPurpose] = useState(template?.purpose ?? '');
  const [notes, setNotes] = useState(template?.notes ?? '');
  const [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);

  const recent = useMemo(() => {
    const seen = new Map<string, Place>();
    for (const r of mine.data ?? []) {
      for (const p of [r.pickup, r.drop]) if (!seen.has(p.address)) seen.set(p.address, p);
    }
    return [...seen.values()].slice(0, 6);
  }, [mine.data]);

  const startAt = date && time ? `${date}T${time}` : '';
  const returnAt = roundTrip && backTime ? `${backDate || date}T${backTime}` : '';
  const timeError =
    startAt && startAt !== start && startAt < openedAt ? 'This time has already passed' : null;
  const returnError =
    startAt && returnAt && returnAt <= startAt ? 'Return must be after the pickup' : null;
  const samePlace = pickup && drop && pickup.address === drop.address;

  // Named in the order of the form, so the hint always points at the next field.
  const missing = [
    !pickup && 'a pickup',
    !drop && 'a drop',
    !time && 'a time',
    roundTrip && !backTime && 'a return time',
    purpose.trim().length < 3 && 'a purpose',
  ].filter((m): m is string => !!m);
  const ready = missing.length === 0 && !timeError && !returnError && !samePlace;
  const selfApproves = hasRole(me, 'hod');

  async function save(e: FormEvent, submit: boolean) {
    e.preventDefault();
    if (!ready || busy) return;
    setBusy(true);
    setError(null);
    const body: CreateRequest = {
      pickup: pickup!,
      drop: drop!,
      startAt: fromLocalInput(startAt),
      returnAt: returnAt ? fromLocalInput(returnAt) : null,
      passengers,
      purpose: purpose.trim(),
      notes: notes.trim() || null,
    };
    try {
      const saved = existing
        ? await patch<TripRequest>(`/requests/${existing.id}`, body)
        : await post<TripRequest>('/requests', { ...body, submit });
      await qc.invalidateQueries({ queryKey: ['requests'] });
      qc.setQueryData(['request', saved.id], saved);
      toast(existing ? 'Changes saved' : submit ? 'Request sent' : 'Draft saved');
      void navigate(`/requests/${saved.id}`, { replace: true, viewTransition: true });
    } catch (err) {
      setError(err);
      setBusy(false);
    }
  }

  const dayValue = date === today ? 'Today' : date === tomorrow ? 'Tomorrow' : '';
  const group = 'space-y-5 border-t border-line pt-6 first:border-t-0 first:pt-0';

  return (
    <div className="mx-auto max-w-2xl">
      <PageHeader
        title={existing ? `Edit ${existing.code}` : 'Request a vehicle'}
        description={
          existing
            ? 'Changes go to your HODs with the request.'
            : selfApproves
              ? 'Your own requests go straight to the transport desk.'
              : 'An HOD approves it, then the transport desk books a vehicle.'
        }
      />
      <form
        onSubmit={(e) => void save(e, true)}
        className="space-y-7 rounded-[1.25rem] border border-line bg-surface p-5 sm:p-8"
      >
        <section aria-label="Where" className={group}>
          <PlaceInput
            key={`pickup-${swaps}`}
            label="Pickup"
            value={pickup}
            onChange={setPickup}
            recent={recent}
          />
          <div className="relative">
            <PlaceInput
              key={`drop-${swaps}`}
              label="Drop"
              value={drop}
              onChange={setDrop}
              recent={recent}
            />
            {pickup && drop && (
              <Button
                variant="quiet"
                className="absolute -top-2.5 right-0"
                onClick={() => {
                  setPickup(drop);
                  setDrop(pickup);
                  setSwaps(swaps + 1);
                }}
              >
                <ArrowDownUp aria-hidden size={16} />
                Swap
              </Button>
            )}
          </div>
          {samePlace && <p className="text-xs text-bad">Pickup and drop are the same place</p>}
        </section>

        <section aria-label="When" className={group}>
          <div className="flex flex-wrap items-center gap-2">
            <div className="min-w-56 flex-1">
              <Segmented
                label="Day"
                options={[
                  { id: 'Today', label: 'Today' },
                  { id: 'Tomorrow', label: 'Tomorrow' },
                ]}
                value={dayValue}
                onPick={(d) => setDate(d === 'Today' ? today : tomorrow)}
              />
            </div>
            <Input
              type="date"
              aria-label="Another day"
              className="!w-auto"
              min={existing ? undefined : today}
              value={date}
              onChange={(e) => setDate(e.target.value)}
            />
          </div>
          <div>
            <div className="mb-3 flex items-end justify-between gap-3">
              <span className="font-semibold">
                Pickup time
                <span className="block text-3xl font-extrabold tracking-tight">
                  {time ? clock(time) : 'Not chosen'}
                </span>
              </span>
              <Input
                type="time"
                aria-label="Exact pickup time"
                className="!w-auto"
                value={time}
                onChange={(e) => setTime(e.target.value)}
                aria-invalid={timeError ? true : undefined}
                required
              />
            </div>
            <TimeSlider
              label="Pickup time"
              value={time}
              onChange={setTime}
              earliest={!existing && date === today ? openedAt.slice(11, 16) : undefined}
            />
            {timeError && <p className="mt-1.5 text-xs text-bad">{timeError}</p>}
          </div>
          <Segmented
            label="Coming back?"
            options={[
              { id: 'one', label: 'One way' },
              { id: 'round', label: 'Round trip' },
            ]}
            value={roundTrip ? 'round' : 'one'}
            onPick={(v) => setRoundTrip(v === 'round')}
          />
          {roundTrip && (
            <div className="arrive grid gap-5 sm:grid-cols-2">
              <TextField
                label="Return time"
                type="time"
                value={backTime}
                onChange={(e) => setBackTime(e.target.value)}
                error={returnError}
                hint="The vehicle stays booked until then"
                required
              />
              <TextField
                label="Return day"
                type="date"
                min={date}
                value={backDate || date}
                onChange={(e) => setBackDate(e.target.value)}
              />
            </div>
          )}
        </section>

        <section aria-label="Who and why" className={group}>
          <div>
            <div className="mb-3 flex items-end justify-between gap-3">
              <span className="font-semibold">
                People travelling
                <span className="block text-xs font-normal text-fg-3">
                  More than 12? Type the number.
                </span>
              </span>
              <Input
                type="number"
                inputMode="numeric"
                aria-label="Exact number of people"
                min={1}
                max={MAX_PEOPLE}
                className="!w-20 text-center text-base font-bold"
                value={passengers}
                onChange={(e) =>
                  setPassengers(Math.min(MAX_PEOPLE, Math.max(1, Number(e.target.value) || 1)))
                }
              />
            </div>
            <PeopleSlider value={passengers} onChange={setPassengers} />
          </div>
          <div className="space-y-2">
            <TextField
              label="Purpose"
              value={purpose}
              onChange={(e) => setPurpose(e.target.value)}
              placeholder="What is the trip for?"
              required
            />
            <Suggestions
              label="Common purposes"
              options={PURPOSES}
              value={purpose}
              onPick={setPurpose}
            />
          </div>
          <TextField
            label="Notes for transport (optional)"
            value={notes}
            onChange={(e) => setNotes(e.target.value)}
            hint="Luggage, accessibility, who to call on site"
          />
        </section>

        <ErrorBanner error={error} />
        <div className="border-t border-line pt-5">
          <p className="mb-3 text-fg-2" aria-live="polite">
            {ready
              ? `Pickup ${formatDay(fromLocalInput(startAt))} at ${time}${returnAt ? `, back by ${backTime}` : ', one way'}.`
              : missing.length > 0
                ? `Still needs ${missing.length > 1 ? `${missing.slice(0, -1).join(', ')} and ${missing.at(-1)}` : missing[0]}.`
                : 'Fix the times or places marked above.'}
          </p>
          <div className="flex flex-wrap gap-2">
            <Button type="submit" size="lg" className="grow sm:grow-0" disabled={busy || !ready}>
              {busy ? 'Saving…' : existing ? 'Save changes' : 'Send request'}
            </Button>
            {!existing && (
              <Button
                variant="secondary"
                size="lg"
                disabled={busy || !ready}
                onClick={(e) => void save(e, false)}
              >
                Save draft
              </Button>
            )}
            <Button variant="quiet" size="lg" onClick={() => void navigate(-1)}>
              Back
            </Button>
          </div>
        </div>
      </form>
    </div>
  );
}
