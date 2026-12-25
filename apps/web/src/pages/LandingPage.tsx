import { useState } from 'react';
import { Logo } from '../components/Logo';
import { Plate } from '../components/Plate';
import { RouteLine, TripProgress } from '../components/Route';
import { Button, ButtonLink } from '../components/ui';
import { STOPS } from '../lib/trip';
import type { Place, RequestStatus } from '../lib/types';

const YEAR = new Date().getFullYear();

/** A made-up trip that visitors can walk through, drawn with the app's own parts. */
const SAMPLE = {
  pickup: { address: 'Sevoke Road, Siliguri, West Bengal', lat: 0, lng: 0 } satisfies Place,
  drop: { address: 'Bagdogra Airport, Darjeeling, West Bengal', lat: 0, lng: 0 } satisfies Place,
};
const STAGES: { status: RequestStatus; title: string; body: string }[] = [
  {
    status: 'pending_approval',
    title: 'Someone asks for a vehicle',
    body: 'They search for the pickup and drop, set the time and say how many are travelling. Every HOD gets an alert.',
  },
  {
    status: 'approved',
    title: 'Any HOD approves',
    body: 'One tap from the phone or the web. If they decline, the requester sees why.',
  },
  {
    status: 'assigned',
    title: 'The transport desk books a vehicle',
    body: 'They see which vehicles and drivers are free for that time. The driver gets the trip on WhatsApp.',
  },
  {
    status: 'in_progress',
    title: 'The trip starts by itself',
    body: 'The GPS tracker notices when the vehicle leaves the pickup. Everyone can follow it on the map.',
  },
  {
    status: 'completed',
    title: 'And ends by itself',
    body: 'When the vehicle reaches the drop, the trip closes and the vehicle is free again.',
  },
];

const ROLES = [
  { name: 'Requesters', body: 'Book a vehicle, see who is driving, and call them if needed.' },
  { name: 'HODs', body: 'Decide on requests from the app or the web, in seconds.' },
  {
    name: 'Transport desk',
    body: 'Work through the queue, see the whole day by vehicle, and watch the fleet on a live map.',
  },
  { name: 'Drivers', body: 'Nothing to install. Trips arrive on WhatsApp.' },
];

/** Public home page for visitors who are not logged in. */
export function LandingPage() {
  return (
    <div className="min-h-dvh bg-canvas">
      <div className="bg-sign text-on-sign">
        <header className="mx-auto flex max-w-6xl items-center justify-between px-5 py-5">
          <Logo className="text-xl" />
          <ButtonLink to="/login" variant="secondary">
            Log in
          </ButtonLink>
        </header>
        <section className="mx-auto max-w-6xl px-5 pt-10 pb-32 md:pt-20 md:pb-40">
          <h1 className="max-w-4xl text-3xl font-extrabold tracking-tight">
            Office vehicles, from request to drop-off.
          </h1>
          <p className="mt-6 max-w-xl text-base text-on-sign-2 md:text-lg">
            Staff ask, an HOD approves, the transport desk sends a car, and everyone can see where
            it is.
          </p>
          <ButtonLink to="/login" size="lg" className="mt-8">
            Log in with WhatsApp
          </ButtonLink>
          <p className="mt-4 text-on-sign-2">No password. We send a code to your mobile number.</p>
        </section>
      </div>

      <main className="mx-auto max-w-6xl px-5">
        <SampleTrip />

        <section className="grid items-center gap-10 py-20 md:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)]">
          <img
            src="/landing/dispatch.jpg"
            alt="The dispatch screen: trips that need a vehicle on the left, free vehicles and drivers on the right"
            className="w-full rounded-lg border border-line"
          />
          <div>
            <h2 className="text-xl font-bold">One place for everyone involved</h2>
            <dl className="mt-6 space-y-5">
              {ROLES.map((r) => (
                <div key={r.name}>
                  <dt className="text-base font-bold">{r.name}</dt>
                  <dd className="text-fg-2">{r.body}</dd>
                </div>
              ))}
            </dl>
          </div>
        </section>
      </main>

      <footer className="border-t border-line">
        <div className="mx-auto flex max-w-6xl flex-col gap-3 px-5 py-8 text-fg-2 sm:flex-row sm:items-center sm:justify-between">
          <p>
            © {YEAR} BlackPrism Private Limited,{' '}
            <a href="https://blackprism.in" className="hover:underline">
              blackprism.in
            </a>
          </p>
          <nav aria-label="Legal" className="flex flex-wrap gap-5">
            <a href="/privacy.html" className="hover:underline">
              Privacy
            </a>
            <a href="/terms.html" className="hover:underline">
              Terms
            </a>
            <a href="/privacy.html#delete-data" className="hover:underline">
              Delete your data
            </a>
            <a href="mailto:admin@blackprism.in" className="hover:underline">
              Contact
            </a>
          </nav>
        </div>
      </footer>
    </div>
  );
}

function SampleTrip() {
  const [i, setI] = useState(0);
  const stage = STAGES[i]!;
  const last = i === STAGES.length - 1;
  return (
    <section
      aria-label="How a trip works"
      className="-mt-20 grid overflow-hidden rounded-lg border border-line bg-surface md:grid-cols-2"
    >
      <div className="p-6 sm:p-8">
        <p className="mb-5 text-xs text-fg-3">Sample trip</p>
        <RouteLine pickup={SAMPLE.pickup} drop={SAMPLE.drop} size="lg" />
        <div className="mt-8">
          <TripProgress status={stage.status} />
        </div>
        <div className="mt-6 flex min-h-10 items-center gap-4">
          {i >= 2 ? (
            <>
              <Plate regNo="WB74AB1234" size="lg" />
              <span className="font-semibold">Suresh is driving</span>
            </>
          ) : (
            <span className="text-fg-3">No vehicle yet</span>
          )}
        </div>
      </div>
      <div className="flex flex-col border-t border-line bg-sunken p-6 sm:p-8 md:border-t-0 md:border-l">
        <div aria-live="polite" className="min-h-40">
          <h2 className="text-xl font-bold">{stage.title}</h2>
          <p className="mt-3 max-w-md text-base text-fg-2">{stage.body}</p>
        </div>
        <div className="mt-auto flex gap-2 pt-6">
          <Button variant="secondary" onClick={() => setI(last ? 0 : i + 1)}>
            {last ? 'Start again' : `Next: ${STOPS[i + 1]!.toLowerCase()}`}
          </Button>
          {i > 0 && !last && (
            <Button variant="quiet" onClick={() => setI(i - 1)}>
              Back
            </Button>
          )}
        </div>
      </div>
    </section>
  );
}
