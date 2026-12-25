import { Check, Moon, Sun, UserRound } from 'lucide-react';
import { useEffect, useRef, useState, type PointerEvent, type ReactNode } from 'react';
import { clock, minutesOf } from '../../lib/clock';
import { useSlidingMark } from '../../lib/use-sliding-mark';

const calm = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ?? true;

/** Two to four answers on one track; the thumb slides to the chosen one. */
export function Segmented<T extends string>({
  label,
  options,
  value,
  onPick,
}: {
  label: string;
  options: readonly { id: T; label: string; icon?: ReactNode }[];
  value: T | '';
  onPick: (v: T) => void;
}) {
  const ref = useSlidingMark('[aria-pressed=true]');
  return (
    <div
      ref={ref}
      role="group"
      aria-label={label}
      className="relative flex w-full rounded-full bg-sunken p-1"
    >
      <span aria-hidden className="slide-mark rounded-full bg-route" />
      {options.map((o) => (
        <button
          key={o.id}
          type="button"
          aria-pressed={value === o.id}
          onClick={() => onPick(o.id)}
          className={`relative flex min-h-10 flex-1 items-center justify-center gap-2 rounded-full px-3 pt-0.5 whitespace-nowrap transition-colors duration-200 ${
            value === o.id ? 'font-bold text-surface' : 'text-fg-2 hover:text-fg'
          }`}
        >
          {o.icon}
          {o.label}
        </button>
      ))}
    </div>
  );
}

/** A real range input (keyboard, touch, screen readers) under our own drawing. */
function Track({
  label,
  valueText,
  value,
  min,
  max,
  onChange,
  children,
  thumb,
}: {
  label: string;
  valueText: string;
  value: number;
  min: number;
  max: number;
  onChange: (n: number) => void;
  children: ReactNode;
  thumb: ReactNode;
}) {
  const share = (value - min) / (max - min);
  return (
    <div className="group/track relative h-12">
      {children}
      <span
        aria-hidden
        className="slide-thumb group-has-focus-visible/track:outline-2 group-has-focus-visible/track:outline-offset-2 group-has-focus-visible/track:outline-route"
        style={{ left: `calc(1.5rem + (100% - 3rem) * ${share})` }}
      >
        {thumb}
      </span>
      <input
        type="range"
        className="ghost-range"
        aria-label={label}
        aria-valuetext={valueText}
        min={min}
        max={max}
        value={value}
        onChange={(e) => onChange(Number(e.target.value))}
      />
    </div>
  );
}

const pad = (n: number) => String(n).padStart(2, '0');
const LAST = 95;

/** A whole day on one track, from midnight to midnight, in steps of 15 minutes. */
export function TimeSlider({
  label,
  value,
  onChange,
  earliest = '00:00',
}: {
  label: string;
  value: string;
  onChange: (hhmm: string) => void;
  /** Times before this can't be picked, and are shaded. */
  earliest?: string;
}) {
  const first = Math.min(LAST, Math.ceil(minutesOf(earliest) / 15));
  const step = value ? minutesOf(value) / 15 : first;
  const day = step >= 24 && step < 73;
  return (
    <div>
      <Track
        label={label}
        valueText={value ? clock(value) : 'Not chosen'}
        value={step}
        min={0}
        max={LAST}
        onChange={(n) => {
          const m = Math.max(first, Math.round(n)) * 15;
          onChange(`${pad(Math.floor(m / 60))}:${pad(m % 60)}`);
        }}
        thumb={
          day ? (
            <Sun size={20} className="text-[#7d4a00]" />
          ) : (
            <Moon size={18} className="text-[#1d2f55]" />
          )
        }
      >
        <span aria-hidden className="day-track absolute inset-0 overflow-hidden rounded-full">
          <span
            className="absolute inset-y-0 left-0 bg-surface/75"
            style={{ width: first ? `calc(1.5rem + (100% - 3rem) * ${first / LAST})` : 0 }}
          />
        </span>
      </Track>
      <div aria-hidden className="mt-1.5 flex justify-between px-1 text-xs text-fg-3">
        <span>12 am</span>
        <span>6 am</span>
        <span>12 pm</span>
        <span>6 pm</span>
        <span>12 am</span>
      </div>
    </div>
  );
}

const SEATS = 12;

/** Seats that fill as you slide. Bigger groups type the number beside it. */
export function PeopleSlider({
  value,
  onChange,
}: {
  value: number;
  onChange: (n: number) => void;
}) {
  const shown = Math.min(value, SEATS);
  return (
    <Track
      label="People travelling"
      valueText={`${value}`}
      value={shown}
      min={1}
      max={SEATS}
      onChange={onChange}
      thumb={<span className="pt-0.5 text-lg font-extrabold text-[#1f130e]">{value}</span>}
    >
      <span aria-hidden className="absolute inset-0 overflow-hidden rounded-full bg-sunken">
        <span
          className="absolute inset-y-0 left-0 rounded-full bg-route-soft transition-[width] duration-200"
          style={{ width: `calc(3rem + (100% - 3rem) * ${(shown - 1) / (SEATS - 1)})` }}
        />
        {Array.from({ length: SEATS }, (_, i) => (
          <UserRound
            key={i}
            size={18}
            strokeWidth={2.5}
            className={`absolute top-1/2 -translate-1/2 transition-[scale,color] duration-300 ${
              i < shown ? 'scale-110 text-route' : 'scale-75 text-line-strong'
            }`}
            style={{ left: `calc(1.5rem + (100% - 3rem) * ${i / (SEATS - 1)})` }}
          />
        ))}
      </span>
    </Track>
  );
}

/** The car, seen from above and driving right. */
export function CarTop({ size = 30 }: { size?: number }) {
  return (
    <svg aria-hidden viewBox="0 0 40 24" width={size} height={size * 0.6}>
      <rect x="1" y="2" width="38" height="20" rx="7" fill="#fff6da" />
      <rect x="23" y="5" width="6" height="14" rx="2.5" fill="#1f130e" />
      <rect x="7" y="5" width="4.5" height="14" rx="2.2" fill="#1f130e" />
      <rect x="36" y="4.5" width="3" height="4" rx="1.5" fill="#fc6b3f" />
      <rect x="36" y="15.5" width="3" height="4" rx="1.5" fill="#fc6b3f" />
    </svg>
  );
}

/**
 * Drive the car to the end to confirm. One click, tap or Enter drives it for you, so it
 * is never slower than a button and needs no dragging.
 */
export function SlideToConfirm({
  label,
  busyLabel,
  onConfirm,
  disabled = false,
}: {
  label: string;
  busyLabel: string;
  onConfirm: () => Promise<unknown> | void;
  disabled?: boolean;
}) {
  const ref = useRef<HTMLButtonElement>(null);
  const drag = useRef({ from: 0, moved: false, on: false });
  const [share, setShare] = useState(0);
  const [held, setHeld] = useState(false);
  const [done, setDone] = useState(false);
  const alive = useRef(true);
  useEffect(() => {
    alive.current = true;
    return () => {
      alive.current = false;
    };
  }, []);

  async function finish() {
    if (done) return;
    setHeld(false);
    setShare(1);
    setDone(true);
    if (!calm()) await new Promise((r) => setTimeout(r, 380));
    try {
      await onConfirm();
    } finally {
      // Still here: it failed, or the list hasn't moved on yet.
      if (alive.current) {
        setDone(false);
        setShare(0);
      }
    }
  }
  const room = () => Math.max(1, (ref.current?.clientWidth ?? 0) - 56);
  const down = (e: PointerEvent) => {
    if (disabled || done || e.button !== 0) return;
    drag.current = { from: e.clientX, moved: false, on: true };
  };
  const move = (e: PointerEvent) => {
    const d = drag.current;
    if (!d.on || done) return;
    const by = e.clientX - d.from;
    if (!d.moved && Math.abs(by) > 5) {
      d.moved = true;
      ref.current?.setPointerCapture(e.pointerId);
      setHeld(true);
    }
    if (d.moved) setShare(Math.min(1, Math.max(0, by / room())));
  };
  const up = () => {
    const d = drag.current;
    if (!d.on) return;
    d.on = false;
    if (!d.moved) return;
    setHeld(false);
    if (share > 0.8) void finish();
    else setShare(0);
  };

  return (
    <button
      ref={ref}
      type="button"
      disabled={disabled}
      aria-busy={done || undefined}
      onPointerDown={down}
      onPointerMove={move}
      onPointerUp={up}
      onPointerCancel={up}
      onClick={() => {
        if (!drag.current.moved) void finish();
        drag.current.moved = false;
      }}
      style={{ '--drive': share } as React.CSSProperties}
      className={`slide-road ${held ? 'is-held' : ''} ${done ? 'is-done' : ''}`}
    >
      <span aria-hidden className="slide-road-fill" />
      <span className="slide-road-label">{done ? busyLabel : label}</span>
      <span aria-hidden className="slide-road-end">
        {done && <Check size={18} strokeWidth={3} />}
      </span>
      <span aria-hidden className="slide-road-car">
        <CarTop size={38} />
      </span>
    </button>
  );
}
