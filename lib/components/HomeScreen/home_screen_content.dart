import 'dart:async';

import 'package:finamp/components/MusicScreen/item_wrapper.dart';
import 'package:finamp/components/MusicScreen/music_screen_tab_view.dart';
import 'package:finamp/extensions/localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:finamp/services/jellyfin_api_helper.dart';
import 'package:finamp/services/pinned_items_sync_service.dart';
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
    unawaited(PinnedItemsSyncService.instance.sync().catchError((_) {}));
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

  void _togglePinned(BaseItemDto item) {
    unawaited(PinnedItemsSyncService.instance.toggle(item.id.raw).then((changed) {
      if (!changed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You can pin up to 10 items.')),
        );
      }
    }));
  }

  @override
  Widget build(BuildContext context) {
    widget.refresh?.callback = _refresh;
    final pinnedItemIds = ref.watch(finampSettingsProvider.pinnedHomeItemIds) ?? const <String>[];
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<BaseItemDto>>(
        future: _itemsFuture,
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <BaseItemDto>[];
          final itemsById = {for (final item in items) item.id.raw: item};
          final orderedItems = [
            ...pinnedItemIds.map((itemId) => itemsById[itemId]).whereType<BaseItemDto>(),
            ...items.where((item) => !pinnedItemIds.contains(item.id.raw)),
          ];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 8, bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  "Home",
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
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
                ...orderedItems.map((item) {
                  final isPinned = pinnedItemIds.contains(item.id.raw);
                  return Dismissible(
                    key: ValueKey('home-item-${item.id.raw}'),
                    direction: DismissDirection.startToEnd,
                    dismissThresholds: const {DismissDirection.startToEnd: 0.2},
                    background: Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 24),
                        child: Icon(
                          isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    confirmDismiss: (_) async {
                      _togglePinned(item);
                      return false;
                    },
                    child: ItemWrapper(
                      key: ValueKey(item.id),
                      item: item,
                      isPinned: isPinned,
                      isGrid: false,
                      forHomeScreen: true,
                    ),
                  );
                }),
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

