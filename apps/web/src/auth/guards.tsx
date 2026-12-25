import type { Role } from '@prismgo/shared';
import type { ReactNode } from 'react';
import { Navigate, useLocation } from 'react-router';
import { Button } from '../components/ui';
import { LandingPage } from '../pages/LandingPage';
import { ProfileSetup } from '../pages/ProfileSetup';
import { canRequest, hasRole, needsProfile, useAuth } from './auth-context';

export function FullPageSpinner() {
  return <div className="flex min-h-dvh items-center justify-center text-fg-3">Loading…</div>;
}

export function Unreachable({ onRetry }: { onRetry: () => void }) {
  return (
    <div className="flex min-h-dvh flex-col items-center justify-center gap-4 px-4 text-center">
      <p className="text-fg-2">Can't reach PrismGo right now. You're still signed in.</p>
      <Button onClick={onRetry}>Try again</Button>
    </div>
  );
}

export function RequireAuth({ children }: { children: ReactNode }) {
  const { state, retry } = useAuth();
  const location = useLocation();
  if (state.status === 'loading') return <FullPageSpinner />;
  if (state.status === 'unreachable') return <Unreachable onRetry={retry} />;
  if (state.status === 'anonymous') {
    // Visitors at the site root see the public home page; deep links go to login.
    if (location.pathname === '/') return <LandingPage />;
    return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  }
  if (needsProfile(state.user)) return <ProfileSetup />;
  return children;
}

export function RequireRole({ roles, children }: { roles: Role[]; children: ReactNode }) {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  if (!hasRole(state.user, ...roles)) return <Navigate to="/" replace />;
  return children;
}

/** For pages about your own requests. */
export function RequireRequester({ children }: { children: ReactNode }) {
  const { state } = useAuth();
  if (state.status !== 'authenticated') return null;
  if (!canRequest(state.user)) return <Navigate to="/" replace />;
  return children;
}
