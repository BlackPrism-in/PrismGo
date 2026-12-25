import { useState, type FormEvent } from 'react';
import { useAuth, useMe } from '../auth/auth-context';
import { SignFrame } from '../components/SignFrame';
import { Button, ErrorBanner, TextField } from '../components/ui';

/** Shown once after a new number's first login. */
export function ProfileSetup() {
  const me = useMe();
  const { saveProfile, logout } = useAuth();
  const [name, setName] = useState(me.name);
  const [email, setEmail] = useState(me.email ?? '');
  const [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (name.trim().length < 2) return setError(new Error('Enter your full name'));
    setBusy(true);
    setError(null);
    try {
      await saveProfile({ name: name.trim(), ...(email.trim() ? { email: email.trim() } : {}) });
    } catch (err) {
      setError(err);
      setBusy(false);
    }
  }

  return (
    <SignFrame>
      <form onSubmit={submit} noValidate className="space-y-5">
        <div>
          <h1 className="text-xl font-bold">Welcome to PrismGo</h1>
          <p className="mt-1 text-fg-2">HODs and drivers will see this name on your trips.</p>
        </div>
        <TextField
          label="Full name"
          autoComplete="name"
          value={name}
          onChange={(e) => setName(e.target.value)}
          autoFocus
        />
        <TextField
          label="Work email (optional)"
          type="email"
          autoComplete="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
        />
        <ErrorBanner error={error} />
        <Button type="submit" size="lg" className="w-full" disabled={busy}>
          {busy ? 'Saving…' : 'Continue'}
        </Button>
        <Button variant="quiet" className="w-full" onClick={() => void logout()}>
          Log out
        </Button>
      </form>
    </SignFrame>
  );
}
