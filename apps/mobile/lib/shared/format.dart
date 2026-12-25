import 'package:intl/intl.dart';
import 'package:prismgo_api/prismgo_api.dart';

final _time = DateFormat('h:mm a');
final _day = DateFormat('EEE d MMM');

/// "Fri 16 Oct, 10:00 am" in the phone's time zone.
String formatDateTime(DateTime d) =>
    '${_day.format(d.toLocal())}, ${formatTime(d)}';
String formatTime(DateTime d) => _time.format(d.toLocal()).toLowerCase();

/// "Today", "Tomorrow", "Yesterday" or "Sat 26 Dec".
String formatDay(DateTime d, {DateTime? now}) {
  final a = d.toLocal();
  final b = (now ?? DateTime.now()).toLocal();
  final days = DateTime.utc(
    a.year,
    a.month,
    a.day,
  ).difference(DateTime.utc(b.year, b.month, b.day)).inDays;
  return switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    _ => _day.format(a),
  };
}

String timeAgo(DateTime d, {DateTime? now}) {
  final mins = (now ?? DateTime.now()).difference(d).inMinutes;
  if (mins < 1) return 'just now';
  if (mins < 60) return '$mins min ago';
  final hours = (mins / 60).round();
  if (hours < 24) return '$hours h ago';
  return formatDateTime(d);
}

String statusLabel(RequestStatus s) => switch (s) {
  RequestStatus.draft => 'Draft',
  RequestStatus.pendingApproval => 'Waiting for approval',
  RequestStatus.approved => 'Waiting for a vehicle',
  RequestStatus.rejected => 'Not approved',
  RequestStatus.assigned => 'Vehicle booked',
  RequestStatus.inProgress => 'On the way',
  RequestStatus.completed => 'Completed',
  RequestStatus.cancelled => 'Cancelled',
};

String timelineLabel(TimelineType t) => switch (t) {
  TimelineType.created => 'Request created',
  TimelineType.submitted => 'Sent for approval',
  TimelineType.autoApproved => 'Approved (requested by an HOD)',
  TimelineType.approved => 'Approved',
  TimelineType.rejected => 'Not approved',
  TimelineType.assigned => 'Vehicle booked',
  TimelineType.reassigned => 'Vehicle or driver changed',
  TimelineType.started => 'Trip started',
  TimelineType.pickedUp => 'Picked up',
  TimelineType.dropped => 'Dropped off',
  TimelineType.ended => 'Trip completed',
  TimelineType.gpsLost => 'GPS signal lost',
  TimelineType.cancelled => 'Cancelled',
};
