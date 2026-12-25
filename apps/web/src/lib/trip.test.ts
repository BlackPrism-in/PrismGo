import { expect, it } from 'vitest';
import { formatDay } from './format';
import { hasLapsed, plateText, sortTrips, splitPlace, stopReached } from './trip';
import type { TripRequest } from './types';

const NOW = Date.parse('2026-12-25T06:00:00Z');
const trip = (id: string, status: TripRequest['status'], startAt: string, returnAt?: string) =>
  ({ id, status, startAt, returnAt: returnAt ?? null, trip: null }) as unknown as TripRequest;

it('keeps trips whose time has passed out of "upcoming"', () => {
  const s = sortTrips(
    [
      trip('later', 'approved', '2026-12-27T06:00:00Z'),
      trip('stale', 'assigned', '2026-11-14T06:00:00Z'),
      trip('soon', 'pending_approval', '2026-12-26T06:00:00Z'),
      trip('driving', 'in_progress', '2026-12-28T06:00:00Z'),
      trip('done', 'completed', '2026-12-20T06:00:00Z'),
    ],
    NOW,
  );
  expect(s.upcoming.map((r) => r.id)).toEqual(['driving', 'soon', 'later']);
  expect(s.lapsed.map((r) => r.id)).toEqual(['stale']);
  expect(s.past.map((r) => r.id)).toEqual(['done']);
});

it('gives a trip its whole window before calling it lapsed', () => {
  expect(hasLapsed(trip('a', 'assigned', '2026-12-25T05:00:00Z'), NOW)).toBe(false);
  expect(hasLapsed(trip('b', 'assigned', '2026-12-25T03:00:00Z'), NOW)).toBe(true);
  expect(
    hasLapsed(trip('c', 'assigned', '2026-12-25T03:00:00Z', '2026-12-25T09:00:00Z'), NOW),
  ).toBe(false);
  expect(hasLapsed(trip('d', 'in_progress', '2026-12-01T03:00:00Z'), NOW)).toBe(false);
});

it('spaces Indian plates and leaves other ids alone', () => {
  expect(plateText('WB74BS4165')).toBe('WB 74 BS 4165');
  expect(plateText('WB73L9779')).toBe('WB 73 L 9779');
  expect(plateText('TRK793729')).toBe('TRK793729');
});

it('names days relative to India time', () => {
  expect(formatDay('2026-12-25T10:00:00Z', NOW)).toBe('Today');
  // 19:00 UTC is already the 26th in India.
  expect(formatDay('2026-12-25T19:00:00Z', NOW)).toBe('Tomorrow');
  expect(formatDay('2026-12-28T10:00:00Z', NOW)).toBe('Mon 28 Dec');
});

it('reads places and progress', () => {
  expect(splitPlace({ address: 'City Centre, Siliguri, West Bengal', lat: 1, lng: 1 })).toEqual({
    name: 'City Centre',
    area: 'Siliguri, West Bengal',
  });
  expect(stopReached('assigned')).toBe(2);
  expect(stopReached('rejected')).toBe(-1);
});
