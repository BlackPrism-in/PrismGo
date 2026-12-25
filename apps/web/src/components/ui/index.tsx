import { X } from 'lucide-react';
import {
  forwardRef,
  useEffect,
  useId,
  useRef,
  type ButtonHTMLAttributes,
  type InputHTMLAttributes,
  type ReactNode,
  type SelectHTMLAttributes,
} from 'react';
import { Link, type LinkProps } from 'react-router';
import { useSlidingMark } from '../../lib/use-sliding-mark';

type Variant = 'primary' | 'secondary' | 'quiet' | 'danger';
type Size = 'md' | 'lg' | 'icon';

const VARIANTS: Record<Variant, string> = {
  primary:
    'bg-action text-on-action hover:bg-action-hover disabled:bg-sunken disabled:text-fg-3 disabled:hover:bg-sunken',
  secondary: 'border border-line-strong bg-surface text-fg hover:bg-sunken disabled:text-fg-3',
  quiet: 'text-route hover:bg-route-soft disabled:text-fg-3',
  danger: 'border border-bad text-bad bg-surface hover:bg-bad-soft disabled:opacity-60',
};
const SIZES: Record<Size, string> = {
  md: 'min-h-10 px-4 pt-0.5 text-sm',
  lg: 'min-h-12 px-5 pt-0.5 text-base',
  icon: 'h-11 w-11 shrink-0',
};
const buttonClass = (variant: Variant, size: Size, extra: string) =>
  `inline-flex items-center justify-center gap-2 rounded-md font-semibold transition-[color,background-color,scale] duration-200 ease-(--settle) enabled:active:scale-[0.96] disabled:cursor-not-allowed ${SIZES[size]} ${VARIANTS[variant]} ${extra}`;

export function Button({
  variant = 'primary',
  size = 'md',
  className = '',
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant; size?: Size }) {
  return <button type="button" className={buttonClass(variant, size, className)} {...props} />;
}

/** Looks like a button, goes somewhere. */
export function ButtonLink({
  variant = 'primary',
  size = 'md',
  className = '',
  ...props
}: LinkProps & { variant?: Variant; size?: Size; className?: string }) {
  return (
    <Link
      viewTransition
      className={buttonClass(variant, size, `active:scale-[0.96] ${className}`)}
      {...props}
    />
  );
}

export function Field({
  label,
  hint,
  error,
  children,
  htmlFor,
}: {
  label: string;
  hint?: string;
  error?: string | null;
  children: ReactNode;
  htmlFor?: string;
}) {
  return (
    <div className="space-y-1.5">
      <label htmlFor={htmlFor} className="block text-sm font-semibold">
        {label}
      </label>
      {children}
      {error ? (
        <p className="text-xs text-bad">{error}</p>
      ) : hint ? (
        <p className="text-xs text-fg-3">{hint}</p>
      ) : null}
    </div>
  );
}

export const inputClass =
  'block min-h-11 w-full rounded-md border border-line-strong bg-surface px-3 pt-0.5 text-sm placeholder:text-fg-3 focus:border-route focus:outline-2 focus:outline-offset-0 focus:outline-route disabled:bg-sunken aria-invalid:border-bad';

export const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  function Input({ className = '', ...props }, ref) {
    return <input ref={ref} className={`${inputClass} ${className}`} {...props} />;
  },
);

export function Select({ className = '', ...props }: SelectHTMLAttributes<HTMLSelectElement>) {
  return <select className={`${inputClass} ${className}`} {...props} />;
}

/** Labelled text input; generates the id that ties label and input together. */
export function TextField({
  label,
  hint,
  error,
  ...props
}: InputHTMLAttributes<HTMLInputElement> & {
  label: string;
  hint?: string;
  error?: string | null;
}) {
  const id = useId();
  return (
    <Field label={label} hint={hint} error={error} htmlFor={id}>
      <Input id={id} aria-invalid={error ? true : undefined} {...props} />
    </Field>
  );
}

/** One-tap answers that fill a field; the field stays editable. */
export function Suggestions({
  label,
  options,
  value,
  onPick,
}: {
  label: string;
  options: readonly string[];
  value: string;
  onPick: (v: string) => void;
}) {
  return (
    <div role="group" aria-label={label} className="flex flex-wrap gap-2">
      {options.map((o) => (
        <button
          key={o}
          type="button"
          aria-pressed={value === o}
          onClick={() => onPick(o)}
          className={`min-h-10 rounded-full border px-4 pt-0.5 text-sm transition-[color,background-color,border-color,scale] duration-200 ease-(--settle) active:scale-95 ${
            value === o
              ? 'border-route bg-route-soft font-semibold text-route'
              : 'border-line bg-surface text-fg-2 hover:border-line-strong'
          }`}
        >
          {o}
        </button>
      ))}
    </div>
  );
}

export function ErrorBanner({ error }: { error: unknown }) {
  if (!error) return null;
  const message = error instanceof Error ? error.message : 'Something went wrong. Try again.';
  return (
    <div role="alert" className="rounded-md bg-bad-soft px-3 py-2.5 text-sm text-bad">
      {message}
    </div>
  );
}

const TONES = {
  route: 'bg-route-soft text-route',
  wait: 'bg-wait-soft text-wait',
  bad: 'bg-bad-soft text-bad',
  action: 'bg-action-soft text-action-ink',
  plain: 'bg-sunken text-fg-2',
} as const;
export type Tone = keyof typeof TONES;

export function Badge({ tone = 'plain', children }: { tone?: Tone; children: ReactNode }) {
  return (
    <span
      className={`inline-flex items-center rounded-sm px-2 pt-1 pb-0.5 text-xs leading-tight font-semibold whitespace-nowrap ${TONES[tone]}`}
    >
      {children}
    </span>
  );
}

/**
 * Native <dialog>: focus trap, Escape and backdrop come from the browser.
 * "dialog" for a short decision; "sheet" slides from the side for a form (from the
 * bottom on phones), so the list behind it stays in view.
 */
export function Modal({
  open,
  title,
  onClose,
  children,
  kind = 'dialog',
}: {
  open: boolean;
  title: string;
  onClose: () => void;
  children: ReactNode;
  kind?: 'dialog' | 'sheet';
}) {
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  useEffect(() => {
    const dialog = ref.current;
    if (!dialog) return;
    if (open && !dialog.open) {
      dialog.showModal?.();
      // showModal() focuses the first focusable element (the close button) and
      // overrides React's autoFocus, so move focus to the first text field.
      dialog
        .querySelector<HTMLElement>(
          'input:not([type=radio]):not([type=checkbox]):not([disabled]), textarea, select',
        )
        ?.focus();
    }
    if (!open && dialog.open) dialog.close?.();
  }, [open]);

  return (
    <dialog
      ref={ref}
      data-kind={kind}
      onClose={onClose}
      onClick={(e) => e.target === ref.current && onClose()}
      aria-labelledby={titleId}
      className={`bg-surface p-0 text-fg backdrop:bg-black/50 ${
        kind === 'sheet'
          ? 'mt-auto mb-0 max-h-[92dvh] w-full max-w-none rounded-t-lg sm:my-0 sm:mr-0 sm:ml-auto sm:h-dvh sm:max-h-none sm:w-[30rem] sm:rounded-none'
          : 'm-auto w-[calc(100%-2rem)] max-w-lg rounded-lg'
      }`}
    >
      {open && (
        <div className="p-5 sm:p-6">
          <div className="mb-5 flex items-start justify-between gap-4">
            <h2 id={titleId} className="pt-1 text-lg font-bold">
              {title}
            </h2>
            <button
              type="button"
              onClick={onClose}
              aria-label="Close"
              className="-mt-1 -mr-2 flex h-10 w-10 items-center justify-center rounded-md text-fg-3 hover:bg-sunken hover:text-fg"
            >
              <X aria-hidden size={20} />
            </button>
          </div>
          {children}
        </div>
      )}
    </dialog>
  );
}

export function PageHeader({
  title,
  description,
  action,
}: {
  title: string;
  description?: ReactNode;
  action?: ReactNode;
}) {
  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div className="min-w-0">
        <h1 className="text-xl font-bold sm:text-2xl">{title}</h1>
        {description && <p className="mt-1 max-w-prose text-fg-2">{description}</p>}
      </div>
      {action}
    </div>
  );
}

export function SectionTitle({ children, count }: { children: ReactNode; count?: number }) {
  return (
    <h2 className="mb-3 text-base font-bold">
      {children}
      {count !== undefined && <span className="ml-2 font-medium text-fg-3">{count}</span>}
    </h2>
  );
}

/** Nothing here: say why, and offer the way forward when there is one. */
export function EmptyState({ children, action }: { children: ReactNode; action?: ReactNode }) {
  return (
    <div className="flex flex-col items-start gap-3 rounded-lg border border-dashed border-line-strong px-5 py-6 text-fg-2">
      <p>{children}</p>
      {action}
    </div>
  );
}

export function Skeleton({ rows = 3, className = 'h-20' }: { rows?: number; className?: string }) {
  return (
    <div role="status" aria-label="Loading" className="space-y-2">
      {Array.from({ length: rows }, (_, i) => (
        <div key={i} className={`animate-pulse rounded-lg bg-sunken ${className}`} />
      ))}
    </div>
  );
}

/** Tabs that change the view, with live counts. */
export function Tabs<T extends string>({
  label,
  tabs,
  value,
  onChange,
}: {
  label: string;
  tabs: { id: T; label: string; count?: number }[];
  value: T;
  onChange: (id: T) => void;
}) {
  const ref = useSlidingMark('[aria-selected=true]');
  return (
    <div className="-mx-4 mb-5 overflow-x-auto px-4 [scrollbar-width:none] sm:mx-0 sm:px-0">
      <div
        ref={ref}
        role="tablist"
        aria-label={label}
        className="relative flex w-max min-w-full border-b border-line"
      >
        <span aria-hidden className="slide-mark slide-mark-line rounded-full bg-route" />
        {tabs.map((t) => (
          <button
            key={t.id}
            type="button"
            role="tab"
            aria-selected={value === t.id}
            onClick={() => onChange(t.id)}
            className={`flex min-h-12 items-center gap-2 px-4 pt-0.5 whitespace-nowrap transition-colors ${
              value === t.id ? 'font-bold text-fg' : 'text-fg-2 hover:text-fg'
            }`}
          >
            {t.label}
            {t.count !== undefined && (
              <span className={value === t.id ? 'text-route' : 'text-fg-3'}>{t.count}</span>
            )}
          </button>
        ))}
      </div>
    </div>
  );
}

/** Columns marked `wide` (and cells with `wideCell`) are left out on phones. */
export function DataTable({
  head,
  children,
}: {
  head: (string | { wide: string })[];
  children: ReactNode;
}) {
  return (
    <div className="overflow-x-auto rounded-lg border border-line bg-surface">
      <table className="min-w-full text-sm">
        <thead>
          <tr className="border-b border-line">
            {head.map((h) => {
              const label = typeof h === 'string' ? h : h.wide;
              return (
                <th
                  key={label}
                  scope="col"
                  className={`px-4 pt-3.5 pb-2.5 text-left text-xs font-semibold whitespace-nowrap text-fg-3 ${typeof h === 'string' ? '' : 'hidden sm:table-cell'}`}
                >
                  {label}
                </th>
              );
            })}
          </tr>
        </thead>
        <tbody className="divide-y divide-line">{children}</tbody>
      </table>
    </div>
  );
}

export function EmptyRow({ colSpan, children }: { colSpan: number; children: ReactNode }) {
  return (
    <tr>
      <td colSpan={colSpan} className="px-4 py-10 text-fg-2">
        {children}
      </td>
    </tr>
  );
}

export const cellClass = 'px-4 py-3 whitespace-nowrap';
export const wideCell = `${cellClass} hidden sm:table-cell`;
/** The first cell's button makes the whole row clickable and reachable by keyboard. */
export const rowClass = 'relative hover:bg-sunken';
export const rowButtonClass =
  "text-left font-semibold after:absolute after:inset-0 after:content-['']";
