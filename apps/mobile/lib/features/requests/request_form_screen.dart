import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';
import 'place_field.dart';
import 'requests_providers.dart';

const _purposes = [
  'Client meeting',
  'Site visit',
  'Airport or station',
  'Office errand',
];

/// New request, a repeat of an earlier one ([againId]), or an edit ([requestId]).
class RequestFormScreen extends ConsumerWidget {
  const RequestFormScreen({super.key, this.requestId, this.againId});

  final String? requestId;
  final String? againId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = requestId ?? againId;
    if (source == null) return const _RequestForm();
    return ref
        .watch(requestProvider(source))
        .when(
          skipLoadingOnReload: true,
          data: (r) =>
              _RequestForm(existing: requestId == null ? null : r, template: r),
          loading: () => Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.error_outline,
              message: errorMessage(e),
            ),
          ),
        );
  }
}

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({this.existing, this.template});

  final RequestDto? existing;

  /// Fills in places, people and purpose; the time only when editing.
  final RequestDto? template;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  late LocationDto? _pickup = widget.template?.pickup;
  late LocationDto? _drop = widget.template?.drop;
  late DateTime _day = _dateOf(widget.existing?.startAt.toLocal() ?? _soon);
  late TimeOfDay _time = TimeOfDay.fromDateTime(
    widget.existing?.startAt.toLocal() ?? _soon,
  );
  late bool _roundTrip = widget.existing?.returnAt != null;

  /// Null means "same day as pickup".
  late DateTime? _backDay = widget.existing?.returnAt == null
      ? null
      : _dateOf(widget.existing!.returnAt!.toLocal());
  late TimeOfDay? _backTime = _timeOf(widget.existing?.returnAt);
  late int _passengers = widget.template?.passengers.toInt() ?? 1;
  late final _purpose = TextEditingController(text: widget.template?.purpose);
  late final _notes = TextEditingController(text: widget.template?.notes);

  /// Changes on swap, so both fields reload their text.
  int _swaps = 0;
  String? _error;
  bool _busy = false;

  /// An hour from now, or tomorrow morning when today is nearly over.
  static final _quarter = const Duration(minutes: 15).inMilliseconds;
  final DateTime _soon = () {
    final now = DateTime.now();
    final soon = DateTime.fromMillisecondsSinceEpoch(
      ((now.millisecondsSinceEpoch + 3600000) / _quarter).ceil() * _quarter,
    );
    return soon.day == now.day
        ? soon
        : DateTime(now.year, now.month, now.day + 1, 9);
  }();

  static DateTime _dateOf(DateTime d) => DateTime(d.year, d.month, d.day);
  static TimeOfDay? _timeOf(DateTime? d) =>
      d == null ? null : TimeOfDay.fromDateTime(d.toLocal());
  static DateTime _join(DateTime d, TimeOfDay t) =>
      DateTime(d.year, d.month, d.day, t.hour, t.minute);

  @override
  void dispose() {
    _purpose.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime get _startAt => _join(_day, _time);
  DateTime? get _returnAt => !_roundTrip || _backTime == null
      ? null
      : _join(_backDay ?? _day, _backTime!);

  /// The first thing in the way of submitting, in the order of the form.
  String? get _missing {
    final start = _startAt;
    if (_pickup == null) return 'Choose a pickup';
    if (_drop == null) return 'Choose a drop';
    if (_pickup!.address == _drop!.address) {
      return 'Pickup and drop are the same place';
    }
    final unchanged =
        widget.existing != null &&
        start.isAtSameMomentAs(widget.existing!.startAt);
    if (!unchanged && start.isBefore(DateTime.now())) {
      return 'This pickup time has already passed';
    }
    if (_roundTrip && _backTime == null) return 'Choose a return time';
    if (_returnAt != null && !_returnAt!.isAfter(start)) {
      return 'Return must be after the pickup';
    }
    if (_purpose.text.trim().length < 3) return 'Say what the trip is for';
    return null;
  }

  Future<DateTime?> _pickDay(DateTime initial, DateTime first) =>
      showDatePicker(
        context: context,
        initialDate: initial.isBefore(first) ? first : initial,
        firstDate: first,
        lastDate: DateTime.now().add(const Duration(days: 180)),
      );

  Future<TimeOfDay?> _pickTime(TimeOfDay? current, {int hoursAhead = 1}) {
    final soon = DateTime.now().add(Duration(hours: hoursAhead));
    return showTimePicker(
      context: context,
      initialTime: current ?? TimeOfDay(hour: soon.hour, minute: 0),
    );
  }

  Future<void> _save({required bool submit}) async {
    if (_missing != null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final actions = ref.read(requestActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final notes = _notes.text.trim();
    try {
      // Send UTC: the API runs in UTC and naive times would shift by +5:30.
      final RequestDto saved;
      if (widget.existing == null) {
        saved = await actions.create(
          CreateRequestDto(
            pickup: _pickup!,
            drop: _drop!,
            startAt: _startAt.toUtc(),
            returnAt: _returnAt?.toUtc(),
            passengers: _passengers,
            purpose: _purpose.text.trim(),
            notes: notes.isEmpty ? null : notes,
            submit: submit,
          ),
        );
      } else {
        saved = await actions.update(
          widget.existing!.id,
          UpdateRequestDto(
            pickup: _pickup,
            drop: _drop,
            startAt: _startAt.toUtc(),
            returnAt: _returnAt?.toUtc(),
            passengers: _passengers,
            purpose: _purpose.text.trim(),
            notes: notes.isEmpty ? null : notes,
          ),
        );
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.existing != null
                ? 'Changes saved'
                : submit
                ? 'Request sent'
                : 'Draft saved',
          ),
        ),
      );
      if (!mounted) return;
      context.pushReplacement('/requests/${saved.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorMessage(e);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = ref.watch(requestsProvider(myRequestsQuery)).value ?? [];
    final recent = <String, LocationDto>{};
    for (final r in mine) {
      recent.putIfAbsent(r.pickup.address, () => r.pickup);
      recent.putIfAbsent(r.drop.address, () => r.drop);
    }
    final places = recent.values.toList();
    final editing = widget.existing != null;
    final missing = _missing;
    final today = _dateOf(DateTime.now());
    final dayLabel = formatDay(_day);
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing ? 'Edit ${widget.existing!.code}' : 'Request a vehicle',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          PlaceField(
            key: ValueKey('pickup-$_swaps'),
            label: 'Pickup',
            initial: _pickup,
            recent: places,
            onChanged: (p) => setState(() => _pickup = p),
          ),
          const SizedBox(height: 14),
          PlaceField(
            key: ValueKey('drop-$_swaps'),
            label: 'Drop',
            initial: _drop,
            recent: places,
            onChanged: (p) => setState(() => _drop = p),
          ),
          if (_pickup != null && _drop != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  final from = _pickup;
                  _pickup = _drop;
                  _drop = from;
                  _swaps++;
                }),
                icon: const Icon(Icons.swap_vert, size: 20),
                label: const Text('Swap'),
              ),
            ),
          const SectionTitle('When'),
          Segmented(
            options: [
              'Today',
              'Tomorrow',
              if (dayLabel != 'Today' && dayLabel != 'Tomorrow')
                dayLabel
              else
                'Other day',
            ],
            selected: dayLabel,
            onSelected: (v) async {
              if (v == 'Today') {
                setState(() => _day = today);
              } else if (v == 'Tomorrow') {
                setState(
                  () => _day = DateTime(today.year, today.month, today.day + 1),
                );
              } else {
                final picked = await _pickDay(_day, today);
                if (picked != null) setState(() => _day = picked);
              }
            },
          ),
          const SizedBox(height: 18),
          // Tap the time for the exact minute; slide for everything else.
          Semantics(
            button: true,
            hint: 'Type an exact time',
            child: InkWell(
              borderRadius: radiusControl,
              onTap: () async {
                final picked = await _pickTime(_time);
                if (picked != null) setState(() => _time = picked);
              },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pickup time', style: context.text.titleSmall),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatTime(_startAt),
                            style: context.text.displaySmall?.copyWith(
                              fontSize: 42,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, color: t.route),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          TimeSlider(
            value: _time,
            earliest: !editing && _day == today ? TimeOfDay.now() : null,
            onChanged: (v) => setState(() => _time = v),
          ),
          const SizedBox(height: 18),
          Segmented(
            options: const ['One way', 'Round trip'],
            selected: _roundTrip ? 'Round trip' : 'One way',
            onSelected: (v) => setState(() => _roundTrip = v == 'Round trip'),
          ),
          if (_roundTrip) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _TimeButton(
                    label: 'Return time',
                    value: _backTime == null
                        ? null
                        : formatTime(_join(_day, _backTime!)),
                    onTap: () async {
                      final picked = await _pickTime(
                        _backTime ?? _time,
                        hoursAhead: 3,
                      );
                      if (picked != null) setState(() => _backTime = picked);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TimeButton(
                    label: 'Return day',
                    value: formatDay(_backDay ?? _day),
                    onTap: () async {
                      final picked = await _pickDay(_backDay ?? _day, _day);
                      if (picked != null) setState(() => _backDay = picked);
                    },
                  ),
                ),
              ],
            ),
          ],
          const SectionTitle('Who and why'),
          Row(
            children: [
              const Expanded(child: Text('People travelling')),
              IconButton.outlined(
                tooltip: 'One less',
                onPressed: _passengers > 1
                    ? () => setState(() => _passengers--)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'One more',
                onPressed: _passengers < 60
                    ? () => setState(() => _passengers++)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 10),
          PeopleSlider(
            value: _passengers,
            onChanged: (v) => setState(() => _passengers = v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _purpose,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Purpose',
              hintText: 'What is the trip for?',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          ChoiceRow(
            options: _purposes,
            selected: _purpose.text,
            onSelected: (v) => setState(() => _purpose.text = v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notes,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notes for transport (optional)',
              hintText: 'Luggage, accessibility, who to call',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Notice(_error!, bad: true),
          ],
        ],
      ),
      // Always in reach, and always says what is still missing.
      bottomNavigationBar: Material(
        color: t.surface,
        shape: Border(top: BorderSide(color: t.line)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  missing ??
                      'Pickup ${formatDateTime(_startAt)}'
                          '${_returnAt == null ? ', one way' : ', back by ${formatTime(_returnAt!)}'}',
                  style: context.text.bodySmall?.copyWith(color: t.fg2),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy || missing != null
                            ? null
                            : () => _save(submit: true),
                        child: Text(
                          _busy
                              ? 'Saving…'
                              : editing
                              ? 'Save changes'
                              : 'Send request',
                        ),
                      ),
                    ),
                    if (!editing)
                      TextButton(
                        onPressed: _busy || missing != null
                            ? null
                            : () => _save(submit: false),
                        child: const Text('Save draft'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Looks like a field, opens a picker.
class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: radiusControl,
      onTap: onTap,
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.expand_more),
        ),
        child: value == null
            ? null
            : Text(value!, style: context.text.titleSmall),
      ),
    ),
  );
}
