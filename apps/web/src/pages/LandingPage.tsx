import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router';
import { Logo } from '../components/Logo';
import { CityMap } from '../components/motion/CityMap';
import { Plate } from '../components/Plate';
import { RouteLine } from '../components/Route';
import { ButtonLink } from '../components/ui';
import { CarTop, Segmented, SlideToConfirm, TimeSlider } from '../components/ui/sliders';
import { MOMENTS } from '../lib/city';
import { clock } from '../lib/clock';
import { setPreferences, usePreferences } from '../lib/preferences';
import { STOPS } from '../lib/trip';

const YEAR = new Date().getFullYear();

/** The sample trip, told while the visitor drives it. One entry per stop. */
const STORY = [
  {
    title: 'Someone asks for a vehicle',
    body: 'Pickup, drop, time, and how many are travelling. Every HOD gets an alert.',
  },
  {
    title: 'Any HOD approves',
    body: 'One slide on the phone or the web. If they decline, the requester sees why.',
  },
  {
    title: 'The transport desk sends a car',
    body: 'They see who is free at that time. The driver gets the trip on WhatsApp.',
  },
  {
    title: 'Everyone can follow it',
    body: 'The GPS tracker notices when the car leaves the pickup, so the trip starts by itself.',
  },
  {
    title: 'And it closes itself',
    body: 'The car reaches the drop, the trip ends, and the vehicle is free again.',
  },
];

const ROLES = [
  { name: 'Requesters', body: 'Book a vehicle, see who is driving, and call them if needed.' },
  { name: 'HODs', body: 'Decide on requests from the app or the web, in seconds.' },
  {
    name: 'Transport desk',
    body: 'Work down the queue, plan the day by vehicle, and watch the fleet live.',
  },
  { name: 'Drivers', body: 'Nothing to install. Trips arrive on WhatsApp.' },
];

/** Public home page for visitors who are not logged in. */
export function LandingPage() {
  return (
    <div className="bg-canvas">
      <Drive />
      <main>
        <TryIt />
        <section aria-labelledby="who" className="mx-auto max-w-6xl px-5 pb-24 md:pb-36">
          <h2 id="who" className="max-w-2xl text-3xl font-extrabold tracking-tight">
            One trip, four people, no phone calls.
          </h2>
          <dl className="mt-12">
            {ROLES.map((r) => (
              <div
                key={r.name}
                className="lane relative grid gap-x-10 gap-y-1 py-7 md:grid-cols-2 md:items-baseline md:py-9"
              >
                <dt className="text-2xl font-extrabold tracking-tight md:text-3xl">{r.name}</dt>
                <dd className="max-w-md text-base text-fg-2 md:text-lg">{r.body}</dd>
              </div>
            ))}
          </dl>
        </section>
      </main>
      <footer className="relative overflow-hidden bg-sign text-on-sign">
        <div className="mx-auto max-w-6xl px-5 pt-20 pb-10 md:pt-32">
          <p className="text-4xl font-extrabold tracking-tighter">Where to?</p>
          <ButtonLink to="/login" size="lg" className="mt-8">
            Log in with WhatsApp
          </ButtonLink>
          <div className="mt-20 flex flex-col gap-3 text-on-sign-2 sm:flex-row sm:items-center sm:justify-between">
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
        </div>
      </footer>
    </div>
  );
}

const cityFocus = (width: number): [number, number] => (width < 768 ? [0.5, 0.3] : [0.68, 0.46]);

/** The opening: scroll, or drag the car, to take the trip from request to drop-off. */
function Drive() {
  const track = useRef<HTMLElement>(null);
  const slider = useRef<HTMLInputElement>(null);
  const road = useRef<HTMLDivElement>(null);
  const progress = useRef(0);
  /** 0 is the opening line, then one per stop. */
  const [stage, setStage] = useState(0);

  useEffect(() => {
    const read = () => {
      const el = track.current;
      if (!el) return;
      const room = el.offsetHeight - window.innerHeight;
      const p = room > 0 ? Math.min(1, Math.max(0, -el.getBoundingClientRect().top / room)) : 0;
      progress.current = p;
      road.current?.style.setProperty('--p', String(p));
      if (slider.current) slider.current.value = String(Math.round(p * 1000));
      setStage(MOMENTS.filter((m) => p >= m).length);
    };
    read();
    window.addEventListener('scroll', read, { passive: true });
    window.addEventListener('resize', read);
    return () => {
      window.removeEventListener('scroll', read);
      window.removeEventListener('resize', read);
    };
  }, []);

  function driveTo(p: number, behavior: ScrollBehavior = 'instant') {
    const el = track.current;
    if (!el) return;
    window.scrollTo({
      top: el.offsetTop + p * (el.offsetHeight - window.innerHeight),
      behavior,
    });
  }

  const panel = (on: boolean) =>
    `absolute inset-x-0 bottom-0 transition-[opacity,translate] duration-500 ease-(--go) md:top-1/2 md:bottom-auto md:-translate-y-1/2 ${
      on
        ? 'opacity-100'
        : 'pointer-events-none translate-y-8 opacity-0 md:-translate-y-[calc(50%-2rem)]'
    }`;

  return (
    <header ref={track} className="relative h-[560vh] bg-sign-2 text-on-sign">
      <div className="sticky top-0 h-dvh overflow-hidden">
        <CityMap progress={progress} focus={cityFocus} className="absolute inset-0" />
        <div aria-hidden className="city-shade absolute inset-0" />

        <div className="relative mx-auto flex h-full max-w-7xl flex-col px-5 md:px-10">
          <div className="flex items-center justify-between py-5">
            <Logo className="text-xl" />
            <Link
              viewTransition
              to="/login"
              className="flex min-h-11 items-center rounded-full border-2 border-on-sign px-5 pt-0.5 font-bold transition-colors duration-200 hover:bg-on-sign hover:text-[#0a3d31] focus-visible:outline-on-sign"
            >
              Log in
            </Link>
          </div>

          <div className="relative min-h-0 flex-1">
            <div className={panel(stage === 0)}>
              <h1 className="max-w-[9ch] text-4xl font-extrabold tracking-tighter">
                Office vehicles that turn up.
              </h1>
              <p className="mt-6 max-w-sm text-base text-on-sign-2 md:text-lg">
                Staff ask, an HOD approves, the transport desk sends a car, and everyone can see
                where it is.
              </p>
              <div className="mt-7 flex flex-wrap items-center gap-3">
                <ButtonLink to="/login" size="lg" tabIndex={stage === 0 ? 0 : -1}>
                  Log in with WhatsApp
                </ButtonLink>
                <button
                  type="button"
                  tabIndex={stage === 0 ? 0 : -1}
                  onClick={() => driveTo(MOMENTS[0] + 0.05, 'smooth')}
                  className="min-h-12 rounded-md px-3 pt-0.5 text-base font-semibold underline decoration-action decoration-2 underline-offset-6"
                >
                  Take a sample trip
                </button>
              </div>
            </div>

            {STORY.map((s, i) => (
              <div key={s.title} aria-hidden={stage !== i + 1} className={panel(stage === i + 1)}>
                <h2 className="max-w-[12ch] text-3xl font-extrabold tracking-tight md:text-[4rem]">
                  {s.title}
                </h2>
                <p className="mt-4 max-w-sm text-base text-on-sign-2 md:mt-6 md:text-lg">
                  {s.body}
                </p>
                {i >= 2 && (
                  <div className="mt-5 flex items-center gap-3 font-semibold">
                    <Plate regNo="WB74AB1234" size="lg" />
                    Suresh is driving
                  </div>
                )}
              </div>
            ))}
          </div>

          <div ref={road} className="drive-road relative mt-6 mb-7 md:mb-9">
            <div className="relative h-14">
              <span aria-hidden className="drive-road-line" />
              <span aria-hidden className="drive-road-done" />
              {MOMENTS.map((m, i) => (
                <span
                  key={m}
                  aria-hidden
                  className={`absolute top-1/2 h-3.5 w-3.5 -translate-1/2 border-[3px] transition-colors duration-300 ${
                    i === MOMENTS.length - 1 ? 'rounded-[3px]' : 'rounded-full'
                  } ${stage > i ? 'border-action bg-action' : 'border-on-sign-2 bg-sign-2'}`}
                  style={{
                    left: `calc(1.75rem + (100% - 3.5rem) * ${i === MOMENTS.length - 1 ? 1 : m})`,
                  }}
                />
              ))}
              <span aria-hidden className="drive-road-car">
                <CarTop size={44} />
              </span>
              <input
                ref={slider}
                type="range"
                min={0}
                max={1000}
                defaultValue={0}
                aria-label="Drive the sample trip"
                aria-valuetext={stage === 0 ? 'Not started' : STORY[stage - 1]!.title}
                onChange={(e) => driveTo(Number(e.target.value) / 1000)}
                className="ghost-range"
              />
            </div>
            <div className="relative h-5 text-xs">
              {MOMENTS.map((m, i) => (
                <span
                  key={m}
                  className={`absolute whitespace-nowrap transition-colors duration-300 ${'-translate-x-1/2'} ${stage === i + 1 ? 'font-bold text-on-sign' : 'hidden text-on-sign-2 sm:inline'}`}
                  style={{
                    left: `calc(1.75rem + (100% - 3.5rem) * ${i === MOMENTS.length - 1 ? 1 : m})`,
                  }}
                >
                  {STOPS[i]}
                </span>
              ))}
              {stage === 0 && (
                <span className="absolute left-0 text-on-sign-2 sm:hidden">
                  Scroll, or drag the car
                </span>
              )}
            </div>
          </div>
        </div>
      </div>
    </header>
  );
}

/** The app's own controls, working, so nobody has to imagine them. */
function TryIt() {
  const [time, setTime] = useState('15:30');
  const [approved, setApproved] = useState(false);
  const { theme } = usePreferences();
  return (
    <section aria-labelledby="try" className="mx-auto max-w-6xl px-5 py-24 md:py-36">
      <h2 id="try" className="max-w-2xl text-3xl font-extrabold tracking-tight">
        Go on, touch it.
      </h2>
      <p className="mt-4 max-w-md text-base text-fg-2 md:text-lg">
        These are the real controls from the app. Nothing you do here is sent anywhere.
      </p>
      <div className="mt-12 grid overflow-hidden rounded-[1.75rem] bg-surface md:grid-cols-5">
        <div className="p-6 md:col-span-3 md:p-10">
          <p className="text-3xl font-extrabold tracking-tight" aria-live="polite">
            {clock(time)}
          </p>
          <p className="mt-1 mb-8 text-base text-fg-2">Slide through the day to pick a time.</p>
          <TimeSlider label="Sample pickup time" value={time} onChange={setTime} />
          <div className="mt-12 max-w-sm">
            <p className="mb-3 text-base text-fg-2">Work late? Switch to night.</p>
            <Segmented
              label="Colours"
              value={theme}
              onPick={(t) => setPreferences({ theme: t })}
              options={[
                { id: 'device', label: 'Auto' },
                { id: 'light', label: 'Day' },
                { id: 'dark', label: 'Night' },
              ]}
            />
          </div>
        </div>
        <div className="flex flex-col bg-route-soft p-6 md:col-span-2 md:p-10">
          <p className="text-lg font-bold">Priya needs a car</p>
          <p className="mb-6 text-fg-2">Client meeting, 3 people</p>
          <RouteLine
            size="lg"
            pickup={{ address: 'Sevoke Road, Siliguri', lat: 0, lng: 0 }}
            drop={{ address: 'Bagdogra Airport, Darjeeling', lat: 0, lng: 0 }}
          />
          <div className="mt-auto pt-10" aria-live="polite">
            {approved ? (
              <div className="flex min-h-13 items-center justify-between gap-3">
                <span className="text-lg font-bold text-route">Approved. Priya knows.</span>
                <button
                  type="button"
                  onClick={() => setApproved(false)}
                  className="min-h-11 font-semibold text-route underline underline-offset-4"
                >
                  Again
                </button>
              </div>
            ) : (
              <SlideToConfirm
                label="Slide to approve"
                busyLabel="Approving…"
                onConfirm={() => setApproved(true)}
              />
            )}
          </div>
        </div>
      </div>
    </section>
  );
}
