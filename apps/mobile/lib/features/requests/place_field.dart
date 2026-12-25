import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prismgo_api/prismgo_api.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';

/// Looks up addresses through the API (`/places/search`). Swappable in tests.
typedef PlaceSearch = Future<List<LocationDto>> Function(String query);

final placeSearchProvider = Provider<PlaceSearch>((ref) {
  final api = ref.watch(apiProvider);
  return (query) async {
    final res = await api.dio.get<List<dynamic>>(
      '/api/v1/places/search',
      queryParameters: {'q': query},
    );
    return [
      for (final p in res.data ?? const [])
        LocationDto(
          address: p['address'] as String,
          lat: (p['lat'] as num).toDouble(),
          lng: (p['lng'] as num).toDouble(),
        ),
    ];
  };
});

/// An address the user picks from search suggestions (or recent places), so every
/// pickup and drop is a real, located place. Typing alone is not accepted.
class PlaceField extends ConsumerStatefulWidget {
  const PlaceField({
    super.key,
    required this.label,
    required this.initial,
    required this.recent,
    required this.onChanged,
  });

  final String label;
  final LocationDto? initial;
  final List<LocationDto> recent;
  final ValueChanged<LocationDto?> onChanged;

  @override
  ConsumerState<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends ConsumerState<PlaceField> {
  late final _address = TextEditingController(text: widget.initial?.address);
  late LocationDto? _selected = widget.initial;
  List<LocationDto> _suggestions = const [];
  final _focus = FocusNode();
  Timer? _debounce;
  int _searchId = 0;
  bool _searching = false;
  bool _searched = false;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.dispose();
    _address.dispose();
    super.dispose();
  }

  void _onTyped(String text) {
    if (_selected != null) widget.onChanged(null);
    _debounce?.cancel();
    setState(() {
      _selected = null;
      _searched = false;
      _searchError = null;
      if (text.trim().length < 3) _suggestions = const [];
    });
    if (text.trim().length >= 3) {
      _debounce = Timer(const Duration(milliseconds: 400), _search);
    }
  }

  Future<void> _search() async {
    final query = _address.text.trim();
    final id = ++_searchId;
    setState(() => _searching = true);
    try {
      final results = await ref.read(placeSearchProvider)(query);
      if (!mounted || id != _searchId) return;
      setState(() {
        _suggestions = results;
        _searched = true;
      });
    } catch (e) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _suggestions = const [];
        _searchError = errorMessage(e);
      });
    } finally {
      if (mounted && id == _searchId) setState(() => _searching = false);
    }
  }

  void _pick(LocationDto place) {
    _debounce?.cancel();
    _searchId++;
    _address.text = place.address;
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = place;
      _suggestions = const [];
      _searching = false;
      _searched = false;
      _searchError = null;
    });
    widget.onChanged(place);
  }

  bool get _failed =>
      _searchError != null || (_searched && _suggestions.isEmpty);

  String? get _hint {
    if (_selected != null || _address.text.trim().isEmpty) return null;
    if (_searchError != null) return _searchError;
    if (_address.text.trim().length < 3) return 'Type at least 3 letters';
    if (_searched && _suggestions.isEmpty) {
      return 'No matching place. Try an area, road or landmark nearby.';
    }
    if (_searched) return 'Choose an address from the list';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // Recent places only while the field is empty and in use, so the form stays short.
    final showRecent =
        _focus.hasFocus && _address.text.trim().isEmpty && _selected == null;
    final options = _suggestions.isNotEmpty
        ? _suggestions
        : showRecent
        ? widget.recent.take(4).toList()
        : const <LocationDto>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: Key('place-${widget.label}'),
          controller: _address,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: 'Search area, road or landmark',
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _selected != null
                ? Icon(
                    Icons.check_circle,
                    color: t.route,
                    semanticLabel: 'Address found',
                  )
                : null,
            // Guidance while typing is not an error; a failed search is.
            helperText: _failed ? null : _hint,
            errorText: _failed ? _hint : null,
            helperMaxLines: 2,
            errorMaxLines: 2,
          ),
          onChanged: _onTyped,
          onSubmitted: (_) {
            if (_address.text.trim().length >= 3) _search();
          },
        ),
        if (options.isNotEmpty) ...[
          const SizedBox(height: 6),
          TripBoard(
            children: [
              for (final p in options)
                ListTile(
                  leading: Icon(
                    _suggestions.isNotEmpty
                        ? Icons.place_outlined
                        : Icons.history,
                    color: _suggestions.isNotEmpty ? t.route : t.fg3,
                  ),
                  title: Text(
                    splitPlace(p).name,
                    style: context.text.titleSmall,
                  ),
                  subtitle: splitPlace(p).area.isEmpty
                      ? null
                      : Text(
                          splitPlace(p).area,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall,
                        ),
                  onTap: () => _pick(p),
                ),
            ],
          ),
          if (_suggestions.isNotEmpty) const _SearchCredit(),
        ],
      ],
    );
  }
}

/// Required by Geoapify's free plan, which the API searches with.
class _SearchCredit extends StatelessWidget {
  const _SearchCredit();

  @override
  Widget build(BuildContext context) {
    Widget link(String text, String url) => InkWell(
      onTap: () => launchUrl(Uri.parse(url)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          text,
          style: context.text.bodySmall?.copyWith(
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
    return Wrap(
      spacing: 12,
      children: [
        link('Powered by Geoapify', 'https://www.geoapify.com/'),
        link(
          '© OpenStreetMap contributors',
          'https://www.openstreetmap.org/copyright',
        ),
      ],
    );
  }
}
