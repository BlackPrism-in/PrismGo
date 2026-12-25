import { expect, it } from 'vitest';
import { canRequest, needsProfile } from './auth-context';

it('asks only for a name after the first login', () => {
  expect(needsProfile({ name: '' })).toBe(true);
  expect(needsProfile({ name: '  ' })).toBe(true);
  expect(needsProfile({ name: 'Neha' })).toBe(false);
});

it('lets requesters ask for a vehicle, but never an HOD', () => {
  expect(canRequest({ roles: ['requester'] })).toBe(true);
  expect(canRequest({ roles: ['hod'] })).toBe(false);
  expect(canRequest({ roles: ['hod', 'requester'] })).toBe(false);
  expect(canRequest({ roles: ['super_admin'] })).toBe(false);
});
