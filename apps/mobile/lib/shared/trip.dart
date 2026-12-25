import 'package:prismgo_api/prismgo_api.dart';

import 'format.dart';

// The same rules as the web app's src/lib/trip.ts.

/// The stops every trip passes, in order.
const tripStops = ['Requested', 'Approved', 'Vehicle', 'On the way', 'Done'];

/// Index of the last stop reached, or -1 for a draft and trips that ended early.
int stopReached(RequestStatus s) => switch (s) {
  RequestStatus.pendingApproval => 0,
  RequestStatus.approved => 1,
  RequestStatus.assigned => 2,
  RequestStatus.inProgress => 3,
  RequestStatus.completed => 4,
  _ => -1,
};

const _open = {
  RequestStatus.draft,
  RequestStatus.pendingApproval,
  RequestStatus.approved,
  RequestStatus.assigned,
  RequestStatus.inProgress,
};

/// When the booking window closes: booked end, return time, or two hours after pickup.
DateTime endsAt(RequestDto r) =>
    r.trip?.scheduledEnd ??
    r.returnAt ??
    r.startAt.add(const Duration(hours: 2));

/// Still open, but its time has gone by without the trip starting.
bool hasLapsed(RequestDto r, {DateTime? now}) =>
    r.status != RequestStatus.inProgress &&
    _open.contains(r.status) &&
    endsAt(r).isBefore(now ?? DateTime.now());

typedef SortedTrips = ({
  List<RequestDto> upcoming,
  List<RequestDto> lapsed,
  List<RequestDto> past,
});

/// Splits trips into what is next, what went stale and what is over.
SortedTrips sortTrips(List<RequestDto> list, {DateTime? now}) {
  int rank(RequestDto r) => r.status == RequestStatus.inProgress ? 0 : 1;
  final open = list.where((r) => _open.contains(r.status));
  return (
    // A trip on the road always comes first.
    upcoming: open.where((r) => !hasLapsed(r, now: now)).toList()
      ..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.startAt.compareTo(b.startAt);
      }),
    lapsed: open.where((r) => hasLapsed(r, now: now)).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt)),
    past: list.where((r) => !_open.contains(r.status)).toList(),
  );
}

/// "City Centre, Siliguri, West Bengal" → name and the rest.
({String name, String area}) splitPlace(LocationDto p) {
  final i = p.address.indexOf(', ');
  return i < 0
      ? (name: p.address, area: '')
      : (name: p.address.substring(0, i), area: p.address.substring(i + 2));
}

String routeTitle(RequestDto r) =>
    '${splitPlace(r.pickup).name} to ${splitPlace(r.drop).name}';

String people(num n) => '$n ${n == 1 ? 'person' : 'people'}';

/// "WB74BS4165" → "WB 74 BS 4165", as painted on the plate.
String plateText(String regNo) {
  final m = RegExp(
    r'^([A-Z]{2})(\d{1,2})([A-Z]{0,3})(\d{4})$',
  ).firstMatch(regNo);
  if (m == null) return regNo;
  return [
    for (var i = 1; i <= 4; i++) m[i]!,
  ].where((p) => p.isNotEmpty).join(' ');
}

/// One sentence on what happens next, so nobody has to ask the transport desk.
/// [mine] is false when an HOD or the transport desk looks at someone else's trip.
String nextStep(RequestDto r, {bool mine = true}) {
  if (hasLapsed(r)) {
    return 'The pickup time has passed and this trip never started. '
        'Cancel it, or request a new one.';
  }
  return switch (r.status) {
    RequestStatus.draft => 'Not sent yet. Submit it so an HOD can approve it.',
    RequestStatus.pendingApproval =>
      mine
          ? "Any HOD can approve this. You'll get an alert when they do."
          : 'Waiting for an HOD to approve or decline it.',
    RequestStatus.approved =>
      'Approved. The transport desk is choosing a vehicle and driver.',
    RequestStatus.assigned =>
      mine
          ? 'Be at the pickup ${_onDay(r.startAt)} at ${formatTime(r.startAt)}. '
                'Look for this number plate.'
          : 'Pickup is ${_onDay(r.startAt)} at ${formatTime(r.startAt)}. '
                'The requester and driver have been told.',
    RequestStatus.inProgress => 'The trip is under way. Follow it on the map.',
    RequestStatus.completed => 'This trip is finished.',
    RequestStatus.rejected =>
      'An HOD declined this request. The reason is in the history.',
    RequestStatus.cancelled =>
      r.cancelReason == null
          ? 'This trip was cancelled.'
          : 'Cancelled: ${r.cancelReason}',
  };
}

String _onDay(DateTime d) {
  final day = formatDay(d);
  return switch (day) {
    'Today' || 'Tomorrow' => day.toLowerCase(),
    _ => 'on $day',
  };
}
