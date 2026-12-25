import { formatIndianMobile } from '@prismgo/shared';
import {
  Car,
  CheckCheck,
  House,
  IdCard,
  LogOut,
  Map as MapIcon,
  Menu,
  Plus,
  Route,
  Send,
  Settings,
  Users,
  type LucideIcon,
} from 'lucide-react';
import { useState } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router';
import {
  canRequest,
  hasRole,
  MASTER_DATA_ROLES,
  ROLE_LABELS,
  useAuth,
  useMe,
} from './auth/auth-context';
import { ApiStatus } from './components/ApiStatus';
import { Logo } from './components/Logo';
import { NotificationBell } from './components/NotificationBell';
import { PreferencesForm } from './components/PreferencesForm';
import { Button, ButtonLink, Modal } from './components/ui';
import { Toaster } from './components/ui/Toaster';
import { useRequests } from './lib/queries';
import { useRealtime } from './lib/realtime';
import { hasLapsed } from './lib/trip';

interface Item {
  to: string;
  label: string;
  icon: LucideIcon;
  roles: readonly ('requester' | 'hod' | 'transport_manager' | 'super_admin')[] | null;
  count?: 'approvals' | 'dispatch';
}

const WORK: Item[] = [
  { to: '/', label: 'Today', icon: House, roles: null },
  { to: '/requests', label: 'My trips', icon: Route, roles: ['requester'] },
  { to: '/approvals', label: 'Approvals', icon: CheckCheck, roles: ['hod'], count: 'approvals' },
  { to: '/dispatch', label: 'Dispatch', icon: Send, roles: MASTER_DATA_ROLES, count: 'dispatch' },
  { to: '/live', label: 'Live map', icon: MapIcon, roles: MASTER_DATA_ROLES },
];
const SETUP: Item[] = [
  { to: '/admin/vehicles', label: 'Vehicles', icon: Car, roles: MASTER_DATA_ROLES },
  { to: '/admin/drivers', label: 'Drivers', icon: IdCard, roles: MASTER_DATA_ROLES },
  { to: '/admin/users', label: 'People', icon: Users, roles: MASTER_DATA_ROLES },
];

export function AppLayout() {
  const me = useMe();
  const { pathname } = useLocation();
  const [more, setMore] = useState(false);
  useRealtime(true);

  const isHod = hasRole(me, 'hod');
  const isManager = hasRole(me, ...MASTER_DATA_ROLES);
  const requests = canRequest(me);
  const allowed = (item: Item) =>
    item.to === '/requests' ? requests : !item.roles || hasRole(me, ...item.roles);
  const work = WORK.filter(allowed);
  const setup = SETUP.filter(allowed);

  const pending = useRequests('scope=approvals&status=pending_approval', isHod);
  const toAssign = useRequests('scope=all&status=approved', isManager);
  const counts = {
    approvals: pending.data?.filter((r) => !hasLapsed(r)).length ?? 0,
    dispatch: toAssign.data?.filter((r) => !hasLapsed(r)).length ?? 0,
  };

  // Phones: four places at most, the rest behind "More".
  const tabs = work.length > 4 ? work.slice(0, 4) : work;
  const overflow = [...work.slice(tabs.length), ...setup];

  return (
    <div className="flex min-h-dvh flex-col md:flex-row">
      <a
        href="#main"
        className="sr-only z-40 rounded-md bg-surface px-4 py-2 focus:not-sr-only focus:fixed focus:top-3 focus:left-3"
      >
        Skip to content
      </a>

      <aside className="vt-side sticky top-0 z-20 hidden h-dvh w-60 shrink-0 flex-col overflow-y-auto bg-sign text-on-sign md:flex">
        <div className="flex h-16 items-center justify-between pr-3 pl-5 text-lg">
          <Logo />
          <NotificationBell />
        </div>
        {requests && (
          <div className="px-3 pt-1 pb-4">
            <ButtonLink to="/requests/new" className="w-full">
              <Plus aria-hidden size={18} />
              Request a vehicle
            </ButtonLink>
          </div>
        )}
        <nav aria-label="Main" className="space-y-0.5 px-3">
          {work.map((item) => (
            <SideLink key={item.to} item={item} count={item.count ? counts[item.count] : 0} />
          ))}
          {setup.length > 0 && (
            <p className="px-3 pt-6 pb-1.5 text-xs text-on-sign-2">Fleet and people</p>
          )}
          {setup.map((item) => (
            <SideLink key={item.to} item={item} count={0} />
          ))}
        </nav>
        <div className="mt-auto border-t border-white/15 p-3">
          <Account />
        </div>
      </aside>

      <header className="sticky top-0 z-20 flex h-14 items-center justify-between bg-sign pr-2 pl-4 text-on-sign md:hidden">
        <Logo className="text-lg" />
        <NotificationBell />
      </header>

      <main id="main" className="vt-page min-w-0 flex-1 px-4 pt-6 pb-28 md:px-8 md:pt-8 md:pb-12">
        <div className="mx-auto max-w-6xl">
          <ApiStatus />
          <Outlet />
        </div>
      </main>

      <nav
        aria-label="Main"
        className="fixed inset-x-0 bottom-0 z-20 flex border-t border-line bg-surface pb-[env(safe-area-inset-bottom)] md:hidden"
      >
        {tabs.map((item) => {
          const count = item.count ? counts[item.count] : 0;
          return (
            <NavLink
              key={item.to}
              viewTransition
              to={item.to}
              end={item.to === '/'}
              className={({ isActive }) =>
                `relative flex min-h-15 flex-1 flex-col items-center justify-center gap-1 text-xs ${isActive ? 'font-bold text-route' : 'text-fg-2'}`
              }
            >
              {({ isActive }) => (
                <>
                  <span
                    className={`flex h-8 w-14 items-center justify-center rounded-full transition-[background-color,scale] duration-300 ease-(--settle) ${isActive ? 'scale-100 bg-route-soft' : 'scale-90'}`}
                  >
                    <item.icon aria-hidden size={22} />
                  </span>
                  {item.label}
                  {count > 0 && (
                    <Count n={count} className="absolute top-1.5 left-[calc(50%+6px)]" />
                  )}
                </>
              )}
            </NavLink>
          );
        })}
        <button
          type="button"
          onClick={() => setMore(true)}
          className={`flex min-h-15 flex-1 flex-col items-center justify-center gap-1 text-xs ${
            overflow.some((i) => pathname.startsWith(i.to)) ? 'font-bold text-route' : 'text-fg-2'
          }`}
        >
          <span className="flex h-8 items-center">
            <Menu aria-hidden size={22} />
          </span>
          More
        </button>
      </nav>
      <Modal open={more} title="More" kind="sheet" onClose={() => setMore(false)}>
        <nav aria-label="More" className="-mx-2 mb-4">
          {overflow.map((item) => (
            <NavLink
              key={item.to}
              viewTransition
              to={item.to}
              onClick={() => setMore(false)}
              className="flex min-h-12 items-center gap-3 rounded-md px-2 text-base font-semibold hover:bg-sunken"
            >
              <item.icon aria-hidden size={20} className="text-route" />
              {item.label}
            </NavLink>
          ))}
        </nav>
        <Account onSurface />
      </Modal>
      <Toaster />
    </div>
  );
}

function Count({ n, className = '' }: { n: number; className?: string }) {
  return (
    <span
      className={`min-w-5 rounded-full bg-action px-1.5 pt-px text-center text-xs leading-5 font-bold text-on-action ${className}`}
    >
      {n > 9 ? '9+' : n}
    </span>
  );
}

function SideLink({ item, count }: { item: Item; count: number }) {
  return (
    <NavLink
      viewTransition
      to={item.to}
      end={item.to === '/'}
      className={({ isActive }) =>
        `relative flex min-h-11 items-center gap-3 rounded-md px-3 pt-0.5 transition-colors focus-visible:outline-sign-mark ${
          isActive
            ? 'bg-sign-2 font-bold text-on-sign'
            : 'text-on-sign-2 hover:bg-sign-2 hover:text-on-sign'
        }`
      }
    >
      {({ isActive }) => (
        <>
          {isActive && (
            <span
              aria-hidden
              className="vt-mark absolute inset-y-2 left-0 w-1 rounded-full bg-action"
            />
          )}
          <item.icon aria-hidden size={18} className="-mt-0.5" />
          <span className="flex-1">{item.label}</span>
          {count > 0 && <Count n={count} />}
        </>
      )}
    </NavLink>
  );
}

function Account({ onSurface = false }: { onSurface?: boolean }) {
  const me = useMe();
  const { logout } = useAuth();
  const [preferences, setPreferences] = useState(false);
  return (
    <div className={onSurface ? 'border-t border-line pt-4' : 'flex items-center gap-2 px-2'}>
      <div className="min-w-0 flex-1">
        <div className="truncate font-semibold">{me.name}</div>
        <div className={`truncate text-xs ${onSurface ? 'text-fg-3' : 'text-on-sign-2'}`}>
          {onSurface && `${formatIndianMobile(me.phone)}, `}
          {me.roles.map((r) => ROLE_LABELS[r]).join(', ')}
        </div>
      </div>
      {onSurface ? (
        <>
          <div className="mt-5">
            <PreferencesForm />
          </div>
          <Button variant="secondary" className="mt-6 w-full" onClick={() => void logout()}>
            Log out
          </Button>
        </>
      ) : (
        <>
          <button
            type="button"
            onClick={() => setPreferences(true)}
            aria-label="Preferences"
            title="Preferences"
            className="flex h-10 w-10 items-center justify-center rounded-md text-on-sign-2 hover:bg-sign-2 hover:text-on-sign focus-visible:outline-sign-mark"
          >
            <Settings aria-hidden size={18} />
          </button>
          <button
            type="button"
            onClick={() => void logout()}
            aria-label="Log out"
            title="Log out"
            className="flex h-10 w-10 items-center justify-center rounded-md text-on-sign-2 hover:bg-sign-2 hover:text-on-sign focus-visible:outline-sign-mark"
          >
            <LogOut aria-hidden size={18} />
          </button>
          <Modal open={preferences} title="Preferences" onClose={() => setPreferences(false)}>
            <PreferencesForm />
          </Modal>
        </>
      )}
    </div>
  );
}
