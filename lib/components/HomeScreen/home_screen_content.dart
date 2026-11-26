import 'package:finamp/components/MusicScreen/item_wrapper.dart';
import 'package:finamp/components/MusicScreen/music_screen_tab_view.dart';
import 'package:finamp/extensions/localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:finamp/services/jellyfin_api_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';

class HomeScreenContent extends ConsumerStatefulWidget {
  const HomeScreenContent({super.key, this.refresh, required this.onAllSongsTap});

  final MusicRefreshCallback? refresh;
  final VoidCallback onAllSongsTap;

  @override
  ConsumerState<HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends ConsumerState<HomeScreenContent> {
  late Future<List<BaseItemDto>> _itemsFuture;

  @override
  void initState() {
    super.initState();
    _itemsFuture = _loadItems();
    widget.refresh?.callback = _refresh;
  }

  Future<List<BaseItemDto>> _loadItems() async {
    final user = GetIt.instance<FinampUserHelper>().currentUser;
    if (user == null || ref.read(finampSettingsProvider.isOffline)) return const [];
    final api = GetIt.instance<JellyfinApiHelper>();
    final libraryId = user.currentView?.id;
    final results = await Future.wait([
      api.getItems(
        includeItemTypes: "Playlist",
        sortBy: "SortName",
        sortOrder: "Ascending",
        limit: 500,
      ),
      api.getItems(
        libraryFilter: libraryId,
        includeItemTypes: "MusicAlbum",
        sortBy: "DatePlayed",
        sortOrder: "Descending",
        limit: 500,
      ),
    ]);
    final playlists = results[0] ?? const <BaseItemDto>[];
    final albums = results[1] ?? const <BaseItemDto>[];
    return [...playlists, ...albums];
  }

  Future<void> _refresh() async {
    setState(() {
      _itemsFuture = _loadItems();
    });
    await _itemsFuture;
  }

  @override
  Widget build(BuildContext context) {
    widget.refresh?.callback = _refresh;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<BaseItemDto>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <BaseItemDto>[];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            children: [
              ListTile(
                leading: const Icon(Icons.music_note),
                title: Text("All Tracks"),
                subtitle: Text(ContentType.tracks.toLocalisedString(context.l10n)),
                onTap: widget.onAllSongsTap,
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
              else if (snapshot.hasError)
                ListTile(title: Text(context.l10n.errorLoadingItems), onTap: _refresh)
              else if (items.isEmpty)
                ListTile(title: Text(context.l10n.noItemsAvailable))
              else
                ...items.map(
                  (item) => ItemWrapper(
                    key: ValueKey(item.id),
                    item: item,
                    isGrid: false,
                    forHomeScreen: false,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Legacy settings preview retained so existing settings routes can compile
/// while the configurable Home section editor is being retired.
@Deprecated('Home now uses a fixed library list.')
class HomeScreenSectionContent extends StatelessWidget {
  const HomeScreenSectionContent({super.key, required this.sectionInfo, this.interactive = true});

  final HomeScreenSectionConfiguration sectionInfo;
  final bool interactive;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
