import 'dart:async';

import 'package:finamp/components/MusicScreen/music_screen_tab_view.dart';
import 'package:finamp/components/PlayerScreen/queue_source_helper.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:finamp/services/album_screen_provider.dart';
import 'package:finamp/services/jellyfin_api_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';

/// Searchable track picker for adding multiple tracks to an existing playlist.
class AddSongsToPlaylistScreen extends ConsumerStatefulWidget {
  const AddSongsToPlaylistScreen({super.key, required this.playlist});

  final BaseItemDto playlist;

  @override
  ConsumerState<AddSongsToPlaylistScreen> createState() => _AddSongsToPlaylistScreenState();
}

class _AddSongsToPlaylistScreenState extends ConsumerState<AddSongsToPlaylistScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final Set<BaseItemDto> _selected = {};
  final List<BaseItemDto> _tracks = [];
  Timer? _searchDebounce;
  bool _loading = false;
  bool _hasMore = true;
  bool _saving = false;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadNearEnd);
    _loadTracks(reset: true);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadNearEnd() {
    if (_scrollController.position.extentAfter < 500) _loadTracks();
  }

  Future<void> _loadTracks({bool reset = false}) async {
    if ((!reset && _loading) || (!reset && !_hasMore)) return;
    if (FinampSettingsHelper.finampSettings.isOffline) {
      setState(() => _error = AppLocalizations.of(context)!.notAvailableInOfflineMode);
      return;
    }
    final request = reset ? ++_request : _request;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _tracks.clear();
        _hasMore = true;
      }
    });
    try {
      final viewId = GetIt.instance<FinampUserHelper>().currentUser!.currentViewId!;
      final result = await GetIt.instance<JellyfinApiHelper>().getItemsWithTotalRecordCount(
        libraryFilter: viewId,
        includeItemTypes: BaseItemDtoType.track.jellyfinName,
        sortBy: 'SortName',
        sortOrder: 'Ascending',
        searchTerm: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
        recursive: true,
        startIndex: _tracks.length,
        limit: 100,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _tracks.addAll(result.items ?? []);
        _hasMore = _tracks.length < result.totalRecordCount;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _addSelected() async {
    setState(() => _saving = true);
    final added = await addItemsToPlaylist(context, _selected.toList(), widget.playlist);
    if (!mounted) return;
    setState(() => _saving = false);
    if (added) {
      ref.invalidate(getAlbumOrPlaylistTracksProvider(widget.playlist));
      musicScreenRefreshStream.add(null);
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.addToPlaylistTitle),
        actions: [
          TextButton(
            onPressed: _selected.isEmpty || _saving ? null : _addSelected,
            child: _saving ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator()) : Text(l10n.addButtonLabel),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.search,
                border: const OutlineInputBorder(),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _loadTracks(reset: true);
                        },
                      ),
              ),
              onChanged: (_) {
                setState(() {});
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 350), () => _loadTracks(reset: true));
              },
            ),
          ),
          Expanded(
            child: _error != null && _tracks.isEmpty
                ? Center(child: Text(_error!, textAlign: TextAlign.center))
                : RefreshIndicator(
                    onRefresh: () => _loadTracks(reset: true),
                    child: ListView.builder(
                      controller: _scrollController,
                      itemCount: _tracks.length + (_loading || _hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _tracks.length) {
                          return _error != null
                              ? ListTile(title: Text(_error!), trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTracks))
                              : const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
                        }
                        final track = _tracks[index];
                        final selected = _selected.contains(track);
                        return CheckboxListTile(
                          value: selected,
                          title: Text(track.name ?? l10n.unknownName, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(track.album ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                          secondary: const Icon(Icons.music_note),
                          onChanged: (value) => setState(() {
                            if (value == true) {
                              _selected.add(track);
                            } else {
                              _selected.remove(track);
                            }
                          }),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
