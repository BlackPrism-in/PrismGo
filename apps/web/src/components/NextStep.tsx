import type { TripRequest } from '../lib/types';
import { hasLapsed } from '../lib/trip';
import { formatDay, formatTime } from '../lib/format';

/**
 * One sentence on what happens next, so nobody has to ask the transport desk.
 * `mine` is false when an HOD or the transport desk looks at someone else's trip.
 */
export function nextStep(r: TripRequest, mine = true): string {
  if (hasLapsed(r)) {
    return 'The pickup time has passed and this trip never started. Cancel it, or request a new one.';
  }
  switch (r.status) {
    case 'draft':
      return 'Not sent yet. Submit it so an HOD can approve it.';
    case 'pending_approval':
      return mine
        ? "Any HOD can approve this. You'll get an alert when they do."
        : 'Waiting for an HOD to approve or decline it.';
    case 'approved':
      return 'Approved. The transport desk is choosing a vehicle and driver.';
    case 'assigned': {
      const day = formatDay(r.startAt);
      const when = `${day === 'Today' || day === 'Tomorrow' ? day.toLowerCase() : `on ${day}`} at ${formatTime(r.startAt)}`;
      return mine
        ? `Be at the pickup ${when}. Look for the number plate below.`
        : `Pickup is ${when}. The requester and driver have been told.`;
    }
    case 'in_progress':
      return 'The trip is under way. Follow it on the map.';
    case 'completed':
      return 'This trip is finished.';
    case 'rejected':
      return 'An HOD declined this request. The reason is in the history.';
    default:
      return r.cancelReason ? `Cancelled: ${r.cancelReason}` : 'This trip was cancelled.';
  }
}
