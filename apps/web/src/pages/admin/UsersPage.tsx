import { formatIndianMobile, ROLES, type Role } from '@prismgo/shared';
import { useDeferredValue, useState, type FormEvent } from 'react';
import { hasRole, ROLE_LABELS, useMe } from '../../auth/auth-context';
import { toast } from '../../lib/toast';
import {
  Badge,
  Button,
  cellClass,
  DataTable,
  EmptyRow,
  ErrorBanner,
  Input,
  Modal,
  PageHeader,
  rowButtonClass,
  rowClass,
  Select,
  Skeleton,
  TextField,
  wideCell,
} from '../../components/ui';
import { useDeleteUser, useSave, useUsers } from '../../lib/queries';
import type { CreateUser, UpdateUser, User } from '../../lib/types';

export function UsersPage() {
  const [q, setQ] = useState('');
  const [role, setRole] = useState('');
  const search = useDeferredValue(q.trim());
  const params = new URLSearchParams(
    Object.entries({ q: search, role }).filter(([, v]) => v),
  ).toString();
  const { data, isLoading, error } = useUsers(params);
  const [editing, setEditing] = useState<User | 'new' | null>(null);

  return (
    <>
      <PageHeader
        title="People"
        description="Anyone can sign in with WhatsApp and request a vehicle. Give HODs and the transport desk their role here."
        action={<Button onClick={() => setEditing('new')}>Add person</Button>}
      />
      <div className="mb-4 grid gap-3 sm:grid-cols-3">
        <Input
          placeholder="Search name or mobile"
          type="search"
          aria-label="Search people"
          value={q}
          onChange={(e) => setQ(e.target.value)}
        />
        <Select aria-label="Filter by role" value={role} onChange={(e) => setRole(e.target.value)}>
          <option value="">All roles</option>
          {ROLES.map((r) => (
            <option key={r} value={r}>
              {ROLE_LABELS[r]}
            </option>
          ))}
        </Select>
      </div>
      <ErrorBanner error={error} />
      {isLoading ? (
        <Skeleton rows={5} className="h-12" />
      ) : (
        <DataTable head={['Name', { wide: 'Mobile' }, 'Roles', { wide: 'Access' }]}>
          {!data?.length ? (
            <EmptyRow colSpan={4}>No one matches. Try a different name, number or role.</EmptyRow>
          ) : (
            data.map((u) => (
              <tr key={u.id} className={rowClass}>
                <td className={cellClass}>
                  <button type="button" className={rowButtonClass} onClick={() => setEditing(u)}>
                    {u.name || 'No name yet'}
                  </button>
                  <div className="text-xs text-fg-3 sm:hidden">{formatIndianMobile(u.phone)}</div>
                </td>
                <td className={`${wideCell} text-fg-2`}>{formatIndianMobile(u.phone)}</td>
                <td className="px-4 py-3">
                  <div className="flex flex-wrap gap-1">
                    {u.roles.map((r) => (
                      <Badge key={r} tone={r === 'requester' ? 'plain' : 'route'}>
                        {ROLE_LABELS[r]}
                      </Badge>
                    ))}
                  </div>
                </td>
                <td className={wideCell}>
                  {u.status === 'active' ? 'Can log in' : <Badge tone="bad">Blocked</Badge>}
                </td>
              </tr>
            ))
          )}
        </DataTable>
      )}
      <Modal
        kind="sheet"
        open={editing !== null}
        title={editing === 'new' ? 'Add person' : 'Edit person'}
        onClose={() => setEditing(null)}
      >
        {editing !== null && (
          <UserForm user={editing === 'new' ? null : editing} onDone={() => setEditing(null)} />
        )}
      </Modal>
    </>
  );
}

function UserForm({ user, onDone }: { user: User | null; onDone: () => void }) {
  const me = useMe();
  const save = useSave<CreateUser | UpdateUser, User>('users', ['users']);
  const [name, setName] = useState(user?.name ?? '');
  const [phone, setPhone] = useState(user ? formatIndianMobile(user.phone) : '');
  const [email, setEmail] = useState(user?.email ?? '');
  const [roles, setRoles] = useState<Role[]>(user?.roles ?? ['requester']);
  const [active, setActive] = useState(user ? user.status === 'active' : true);
  const isSelf = user?.id === me.id;
  const remove = useDeleteUser();
  const [confirming, setConfirming] = useState(false);
  const canDelete = user !== null && !isSelf && hasRole(me, 'super_admin');

  function deleteUser() {
    if (!user) return;
    remove.mutate(user.id, {
      onSuccess: () => {
        toast(`Deleted ${user.name}`);
        onDone();
      },
    });
  }

  function toggleRole(role: Role) {
    setRoles((current) =>
      current.includes(role) ? current.filter((r) => r !== role) : [...current, role],
    );
  }

  function submit(e: FormEvent) {
    e.preventDefault();
    const body: UpdateUser = {
      name,
      phone,
      email: email || null,
      roles,
      ...(user ? { status: active ? 'active' : 'inactive' } : {}),
    };
    save.mutate(
      { id: user?.id, body },
      {
        onSuccess: () => {
          toast(user ? `Saved ${name}` : `Added ${name}`);
          onDone();
        },
      },
    );
  }

  return (
    <form onSubmit={submit} className="space-y-4">
      <TextField label="Name" value={name} onChange={(e) => setName(e.target.value)} required />
      <TextField
        label="Mobile number"
        type="tel"
        value={phone}
        onChange={(e) => setPhone(e.target.value)}
        hint="Used to log in"
        required
      />
      <TextField
        label="Email"
        type="email"
        value={email}
        onChange={(e) => setEmail(e.target.value)}
        hint="Optional"
      />
      <fieldset className="space-y-2">
        <legend className="mb-1 font-semibold">Roles</legend>
        <div className="grid grid-cols-2 gap-x-2">
          {ROLES.map((r) => (
            <label key={r} className="flex min-h-11 items-center gap-2.5">
              <input
                type="checkbox"
                checked={roles.includes(r)}
                onChange={() => toggleRole(r)}
                className="h-4.5 w-4.5"
              />
              {ROLE_LABELS[r]}
            </label>
          ))}
        </div>
      </fieldset>
      {user && (
        <label className="flex min-h-11 items-center gap-2.5">
          <input
            type="checkbox"
            checked={active}
            disabled={isSelf}
            onChange={(e) => setActive(e.target.checked)}
            className="h-4.5 w-4.5"
          />
          Can log in {isSelf && <span className="text-fg-3">(you can't block yourself)</span>}
        </label>
      )}
      <ErrorBanner error={save.error ?? remove.error} />
      <div className="flex justify-end gap-2">
        {canDelete && (
          <Button
            variant="danger"
            className="mr-auto"
            disabled={confirming || save.isPending}
            onClick={() => setConfirming(true)}
          >
            Delete
          </Button>
        )}
        <Button variant="secondary" onClick={onDone}>
          Cancel
        </Button>
        <Button type="submit" disabled={save.isPending || roles.length === 0 || !name || !phone}>
          {save.isPending ? 'Saving…' : 'Save'}
        </Button>
      </div>
      {confirming && user && (
        <div role="alertdialog" aria-label="Confirm delete" className="rounded-md bg-bad-soft p-4">
          <p className="mb-3 text-bad">
            Delete {user.name} permanently? This can't be undone. To only stop them logging in,
            untick “Can log in” instead.
          </p>
          <div className="flex gap-2">
            <Button variant="danger" disabled={remove.isPending} onClick={deleteUser}>
              {remove.isPending ? 'Deleting…' : 'Delete permanently'}
            </Button>
            <Button variant="quiet" onClick={() => setConfirming(false)}>
              Keep
            </Button>
          </div>
        </div>
      )}
    </form>
  );
}
