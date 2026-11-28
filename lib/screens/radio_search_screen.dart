import 'dart:async';
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart' as jf;
import 'package:finamp/models/radio_station.dart';
import 'package:finamp/services/queue_service.dart';
import 'package:finamp/services/music_player_background_task.dart';
import 'package:finamp/services/radio_favorites_service.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:hive_ce_flutter/hive_flutter.dart';

class RadioSearchScreen extends StatefulWidget {
  const RadioSearchScreen({super.key, required this.query, required this.onQueryChanged, required this.controller, required this.focusNode});
  final String query;
  final ValueChanged<String> onQueryChanged;
  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  State<RadioSearchScreen> createState() => _RadioSearchScreenState();
}

class _RadioSearchScreenState extends State<RadioSearchScreen> {
  Timer? _debounce;
  int _requestId = 0;
  bool _loading = false;
  bool _showMyRadios = false;
  String? _selectedCategory;
  String? _error;
  List<RadioStation> _stations = [];
  List<RadioStation> _searchStations = [];
  List<Map<String, dynamic>> _matchingTags = [];
  Box<String>? _favorites;
  StreamSubscription<BoxEvent>? _favoritesSubscription;

  @override
  void initState() {
    super.initState();
    _openFavorites();
  }

  Future<void> _openFavorites() async {
    try { await GetIt.instance<RadioFavoritesService>().sync(); } catch (_) {}
    final box = Hive.isBoxOpen('RadioStations')
        ? Hive.box<String>('RadioStations')
        : await Hive.openBox<String>('RadioStations');
    if (!mounted) return;
    _favorites = box;
    _favoritesSubscription = box.watch().listen((_) {
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  List<RadioStation> get _favoriteStations => (_favorites?.values ?? const <String>[])
      .map((value) => RadioStation.fromJson(jsonDecode(value) as Map<String, dynamic>))
      .toList();

  Future<void> _toggleFavorite(RadioStation station) async {
    if (_favorites == null) return;
    final changed = await GetIt.instance<RadioFavoritesService>().toggle(station);
    if (!changed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can save up to 30 radio stations.')),
      );
    }
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant RadioSearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) _search(widget.query);
  }

  Future<void> _search(String query) async {
    final requestId = ++_requestId;
    _debounce?.cancel();
    if (query.isNotEmpty) {
      _showMyRadios = false;
      _selectedCategory = null;
    }
    if (query.isEmpty) {
      setState(() { _stations = []; _searchStations = []; _matchingTags = []; _loading = false; _error = null; });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() { _loading = true; _error = null; });
      try {
        final uri = Uri.https('de1.api.radio-browser.info', '/json/stations/search', {
          'name': query, 'limit': '100', 'hidebroken': 'true', 'order': 'votes', 'reverse': 'true',
        });
        final tagsUri = Uri.https('de1.api.radio-browser.info', '/json/tags/$query', {'limit': '20', 'order': 'stationcount', 'reverse': 'true'});
        final responses = await Future.wait([
          http.get(uri, headers: {'User-Agent': 'Finamp'}).timeout(const Duration(seconds: 15)),
          http.get(tagsUri, headers: {'User-Agent': 'Finamp'}).timeout(const Duration(seconds: 15)),
        ]);
        if (responses[0].statusCode != 200) throw Exception('Radio Browser returned HTTP ${responses[0].statusCode}');
        if (responses[1].statusCode != 200) throw Exception('Radio Browser returned HTTP ${responses[1].statusCode}');
        final values = jsonDecode(responses[0].body) as List<dynamic>;
        final tags = (jsonDecode(responses[1].body) as List<dynamic>).cast<Map<String, dynamic>>();
        final stations = values.map((item) => RadioStation.fromJson(item as Map<String, dynamic>)).where((s) => Uri.tryParse(s.url)?.hasScheme == true).toList();
        if (!mounted || requestId != _requestId) return;
        setState(() { _searchStations = stations; _matchingTags = tags; _loading = false; });
      } catch (error) {
        if (!mounted || requestId != _requestId) return;
        setState(() { _error = error.toString(); _loading = false; });
      }
    });
  }

  Future<void> _loadCategory(String tag) async {
    final requestId = ++_requestId;
    _debounce?.cancel();
    setState(() {
      _showMyRadios = false;
      _selectedCategory = tag;
      _loading = true;
      _error = null;
    });
    try {
      final uri = Uri.https('de1.api.radio-browser.info', '/json/stations/search', {
        'tag': tag,
        'limit': '20',
        'hidebroken': 'true',
        'order': 'votes',
        'reverse': 'true',
      });
      final response = await http.get(uri, headers: {'User-Agent': 'Finamp'}).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('Radio Browser returned HTTP ${response.statusCode}');
      final values = jsonDecode(response.body) as List<dynamic>;
      final stations = values
          .map((item) => RadioStation.fromJson(item as Map<String, dynamic>))
          .where((station) => Uri.tryParse(station.url)?.hasScheme == true)
          .toList()
          .reversed
          .toList();
      if (!mounted || requestId != _requestId) return;
      setState(() { _stations = stations; _loading = false; });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() { _error = error.toString(); _loading = false; });
    }
  }

  Future<void> _play(RadioStation station) async {
    final stationImages = Hive.isBoxOpen('RadioStationImages')
        ? Hive.box<String>('RadioStationImages')
        : await Hive.openBox<String>('RadioStationImages');
    if (station.favicon != null) {
      await stationImages.put(station.id, station.favicon!);
    } else {
      await stationImages.delete(station.id);
    }
    final item = jf.BaseItemDto(id: jf.BaseItemId(station.id), name: station.name, type: 'Audio', path: station.url, album: 'Internet radio');
    await GetIt.instance<QueueService>().startPlayback(
      items: [item],
      source: QueueItemSource.rawId(
        type: QueueItemSourceType.radio,
        name: QueueItemSourceName(type: QueueItemSourceNameType.radio, localizationParameter: station.name),
        id: station.url,
      ),
      beginPlaying: true,
    );
    // Queue replacement schedules autoplay, but its first play command can
    // arrive before the queue service has observed the new current item.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    unawaited(GetIt.instance<MusicPlayerBackgroundTask>().play(disableFade: true));
    unawaited(http.get(Uri.https('de1.api.radio-browser.info', '/json/url/${station.id}'), headers: {'User-Agent': 'Finamp'}).catchError((_) => http.Response('', 500)));
  }

  void _showStationDetails(RadioStation station) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Text(station.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...station.toJson().entries.map((entry) => _metadataTile(entry.key, entry.value)),
              const Divider(),
              Text('ICY stream metadata', style: Theme.of(context).textTheme.titleMedium),
              StreamBuilder<Map<String, dynamic>?>(
                stream: GetIt.instance<MusicPlayerBackgroundTask>().radioIcyMetadataStream,
                builder: (context, snapshot) {
                  final activeStationId = GetIt.instance<QueueService>().getCurrentTrack()?.baseItem.id.raw;
                  if (activeStationId != station.id) {
                    return const ListTile(title: Text('Play this station to view its live ICY metadata'));
                  }
                  final metadata = snapshot.data;
                  if (metadata == null) return const ListTile(title: Text('No ICY metadata received yet'));
                  return Column(
                    children: metadata.entries.map((entry) => _metadataTile(entry.key, entry.value)).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metadataTile(String label, dynamic value) => ListTile(
    dense: true,
    title: Text(label),
    subtitle: SelectableText(value?.toString().isNotEmpty == true ? value.toString() : '—'),
  );

  @override
  void dispose() { _debounce?.cancel(); _favoritesSubscription?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 30, 16, 4),
      child: SizedBox(height: 40, child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(isDense: true, prefixIcon: const Icon(Icons.search, size: 20), hintText: 'Search radio stations', contentPadding: const EdgeInsets.symmetric(vertical: 8), suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: () { widget.controller.clear(); widget.onQueryChanged(''); })),
        onChanged: widget.onQueryChanged,
      )),
    ),
    Expanded(child: _favorites == null ? const Center(child: CircularProgressIndicator()) : _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? Center(child: Text(_error!)) : ListView.builder(
      itemCount: _showMyRadios ? _favoriteStations.length + 1 : _selectedCategory != null ? _stations.length + 1 : widget.query.isEmpty ? 6 : _matchingTags.length + _searchStations.length,
      itemBuilder: (context, index) {
        if (widget.query.isEmpty && !_showMyRadios && _selectedCategory == null) {
          const categories = ['Pop', 'Hits', 'Rock', 'Jazz', 'House'];
          if (index > 0) {
            final category = categories[index - 1];
            return ListTile(
              leading: const Icon(Icons.local_fire_department_outlined),
              title: Text(category),
              subtitle: const Text('20 popular stations'),
              onTap: () => _loadCategory(category.toLowerCase()),
            );
          }
          return ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('My radios'),
            subtitle: Text('${_favoriteStations.length} saved stations'),
            onTap: () => setState(() => _showMyRadios = true),
          );
        }
        if (_showMyRadios && index == 0) {
          return ListTile(
            leading: const Icon(Icons.arrow_back),
            title: const Text('Back to radio search'),
            onTap: () => setState(() => _showMyRadios = false),
          );
        }
        if (_selectedCategory != null && index == 0) {
          return ListTile(
            leading: const Icon(Icons.arrow_back),
            title: Text(widget.query.isNotEmpty ? 'Back to search results' : 'Back to Radio categories'),
            onTap: () => setState(() { _selectedCategory = null; _stations = []; }),
          );
        }
        if (!_showMyRadios && _selectedCategory == null && widget.query.isNotEmpty && index < _matchingTags.length) {
          final tag = _matchingTags[index];
          final name = tag['name']?.toString() ?? '';
          return ListTile(
            leading: const Icon(Icons.label_outline),
            title: Text(name),
            subtitle: Text('${tag['stationcount'] ?? 0} stations'),
            onTap: () => _loadCategory(name),
          );
        }
        final stations = _showMyRadios ? _favoriteStations : _selectedCategory != null ? _stations : widget.query.isNotEmpty ? _searchStations : _stations;
        if (stations.isEmpty) {
          return ListTile(
            title: Text(_showMyRadios ? 'No favorite stations yet' : 'No stations found for this category'),
          );
        }
        final station = stations[index - (_showMyRadios || _selectedCategory != null ? 1 : 0) - (!_showMyRadios && _selectedCategory == null && widget.query.isNotEmpty ? _matchingTags.length : 0)];
        final details = [station.countryCode ?? station.country, station.state, station.language, station.tags, station.codec, if ((station.bitrate ?? 0) > 0) '${station.bitrate} kbps', if (station.hls) 'HLS'].where((s) => s != null && s.isNotEmpty).join(' · ');
        final faviconUri = Uri.tryParse(station.favicon ?? '');
        return ListTile(
          leading: faviconUri != null && faviconUri.hasScheme
              ? Image.network(station.favicon!, width: 40, height: 40, errorBuilder: (_, __, ___) => const Icon(Icons.radio))
              : const Icon(Icons.radio),
          title: Text(station.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: details.isEmpty ? null : Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => _play(station),
          onLongPress: () => _showStationDetails(station),
          trailing: IconButton(
            tooltip: (_favorites?.containsKey(station.id) ?? false) ? 'Remove favorite' : 'Add favorite',
            icon: Icon((_favorites?.containsKey(station.id) ?? false) ? Icons.favorite : Icons.favorite_outline),
            color: (_favorites?.containsKey(station.id) ?? false) ? Colors.red : null,
            onPressed: () => _toggleFavorite(station),
          ),
        );
      },
    )),
  ]);
}
