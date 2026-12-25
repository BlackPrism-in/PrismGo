import { formatIndianMobile, normalizeIndianMobile } from '@prismgo/shared';
import { useId, useState, type FormEvent } from 'react';
import { Navigate, useLocation } from 'react-router';
import { useAuth } from '../auth/auth-context';
import { FullPageSpinner, Unreachable } from '../auth/guards';
import { SignFrame } from '../components/SignFrame';
import { Button, ErrorBanner, TextField } from '../components/ui';

type Step = { kind: 'phone' } | { kind: 'code'; phone: string; devCode?: string };

export function LoginPage() {
  const { state, requestCode, verifyCode, retry } = useAuth();
  const location = useLocation();
  const [step, setStep] = useState<Step>({ kind: 'phone' });
  const [phoneInput, setPhoneInput] = useState('');
  const [code, setCode] = useState('');
  const [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);

  if (state.status === 'loading') return <FullPageSpinner />;
  if (state.status === 'unreachable') return <Unreachable onRetry={retry} />;
  if (state.status === 'authenticated') {
    const from = (location.state as { from?: string } | null)?.from ?? '/';
    return <Navigate to={from} replace />;
  }

  const phoneError =
    phoneInput.length >= 10 && !normalizeIndianMobile(phoneInput)
      ? 'Enter a valid 10-digit mobile number'
      : null;

  async function sendCode(e: FormEvent) {
    e.preventDefault();
    const phone = normalizeIndianMobile(phoneInput);
    if (!phone) return setError(new Error('Enter a valid 10-digit mobile number'));
    setBusy(true);
    setError(null);
    try {
      const res = await requestCode(phone);
      setCode('');
      setStep({ kind: 'code', phone, devCode: res.devCode });
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  }

  async function submitCode(e: FormEvent) {
    e.preventDefault();
    if (step.kind !== 'code' || busy) return;
    if (code.length !== 6) return setError(new Error('Enter the 6-digit code'));
    setBusy(true);
    setError(null);
    try {
      await verifyCode(step.phone, code);
    } catch (err) {
      setError(err);
      setBusy(false);
    }
  }

  return (
    <SignFrame>
      {step.kind === 'phone' ? (
        <form onSubmit={sendCode} className="space-y-5" noValidate>
          <div>
            <h1 className="text-xl font-bold">Log in</h1>
            <p className="mt-1 text-fg-2">New here? Log in the same way to create your account.</p>
          </div>
          <TextField
            label="Mobile number"
            type="tel"
            inputMode="tel"
            autoComplete="tel"
            placeholder="98123 45678"
            value={phoneInput}
            onChange={(e) => setPhoneInput(e.target.value)}
            error={phoneError}
            hint="We'll send a 6-digit code on WhatsApp"
            autoFocus
          />
          <ErrorBanner error={error} />
          <Button type="submit" size="lg" className="w-full" disabled={busy || !phoneInput}>
            {busy ? 'Sending…' : 'Send code'}
          </Button>
        </form>
      ) : (
        <form onSubmit={submitCode} className="space-y-5" noValidate>
          <div>
            <h1 className="text-xl font-bold">Enter code</h1>
            <p className="mt-1 text-fg-2">Check WhatsApp on {formatIndianMobile(step.phone)}.</p>
          </div>
          {step.devCode && (
            <p className="rounded-md bg-wait-soft px-3 pt-2.5 pb-2 text-wait">
              Test code: <span className="font-bold">{step.devCode}</span>
            </p>
          )}
          <CodeBoxes value={code} onChange={setCode} wrong={!!error} />
          <ErrorBanner error={error} />
          {/* Enabled while the code is incomplete: a disabled submit button stops Enter
              from submitting, e.g. when Enter follows an autofilled code. */}
          <Button type="submit" size="lg" className="w-full" disabled={busy}>
            {busy ? 'Checking…' : 'Log in'}
          </Button>
          <div className="-mx-4 flex justify-between">
            <Button
              variant="quiet"
              onClick={() => {
                setStep({ kind: 'phone' });
                setError(null);
              }}
            >
              Change number
            </Button>
            <Button variant="quiet" disabled={busy} onClick={(e) => void sendCode(e)}>
              Resend code
            </Button>
          </div>
        </form>
      )}
      <nav aria-label="Legal" className="mt-10 flex gap-5 text-xs text-fg-3">
        <a href="/" className="hover:text-fg hover:underline">
          Home
        </a>
        <a href="/privacy.html" className="hover:text-fg hover:underline">
          Privacy
        </a>
        <a href="/terms.html" className="hover:text-fg hover:underline">
          Terms
        </a>
      </nav>
    </SignFrame>
  );
}

/** One real text field (so autofill and paste work) drawn as six boxes. */
function CodeBoxes({
  value,
  onChange,
  wrong,
}: {
  value: string;
  onChange: (v: string) => void;
  wrong: boolean;
}) {
  const id = useId();
  return (
    <div className="space-y-1.5">
      <label htmlFor={id} className="block font-semibold">
        6-digit code
      </label>
      <div className={`group relative ${wrong ? 'shake' : ''}`}>
        <div aria-hidden className="grid grid-cols-6 gap-2">
          {Array.from({ length: 6 }, (_, i) => (
            <span
              key={i}
              className={`flex h-14 items-center justify-center rounded-md border-2 pt-1 text-xl font-extrabold transition-colors duration-200 ${
                value[i]
                  ? 'border-route bg-route-soft'
                  : i === value.length
                    ? 'border-line-strong group-focus-within:border-action'
                    : 'border-line'
              }`}
            >
              {value[i] && (
                <span key={value[i]} className="digit-in">
                  {value[i]}
                </span>
              )}
            </span>
          ))}
        </div>
        <input
          id={id}
          inputMode="numeric"
          autoComplete="one-time-code"
          maxLength={6}
          value={value}
          onChange={(e) => onChange(e.target.value.replace(/\D/g, ''))}
          className="absolute inset-0 w-full opacity-0"
          autoFocus
        />
      </div>
    </div>
  );
}
