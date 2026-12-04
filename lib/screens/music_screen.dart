import 'package:finamp/components/HomeScreen/finamp_music_screen_header.dart';
import 'package:finamp/components/HomeScreen/home_screen_content.dart';
import 'package:finamp/components/MusicScreen/artist_type_selection_row.dart';
import 'package:finamp/components/MusicScreen/item_wrapper.dart';
import 'package:finamp/components/MusicScreen/music_screen_tab_view.dart';
import 'package:finamp/components/AlbumScreen/track_list_tile.dart';
import 'package:finamp/components/MusicScreen/sort_and_filter_row.dart';
import 'package:finamp/components/now_playing_bar.dart';
import 'package:finamp/components/finamp_bottom_navigation_bar.dart';
import 'package:finamp/extensions/localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/music_models.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:finamp/services/item_by_id_provider.dart';
import 'package:finamp/services/music_providers.dart';
import 'package:finamp/services/music_screen_navigation.dart';
import 'package:finamp/screens/settings_screen.dart';
import 'package:finamp/screens/radio_search_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:logging/logging.dart';

import '../models/jellyfin_models.dart';

final _musicScreenLogger = Logger("MusicScreen");

class MusicScreen extends ConsumerStatefulWidget {
  const MusicScreen({super.key, this.singleTabConfig, this.initialTab, this.allowFilters});

  /// The initial tab type to show. Can also be provided as an argument in a named route
  final ContentType? initialTab;
  final bool Function(ItemFilter)? allowFilters;

  static const routeName = "/music";

  // Optional parameters for genre and tab filtering
  final HomeScreenSectionConfiguration? singleTabConfig;

  bool get showHeader => singleTabConfig == null;

  @override
  ConsumerState<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends ConsumerState<MusicScreen> with TickerProviderStateMixin {
  bool isSearching = false;
  bool isRadioSearching = false;
  bool isAccountPage = false;
  TextEditingController textEditingController = TextEditingController();
  final FocusNode radioSearchFocusNode = FocusNode();
  final FocusNode searchFocusNode = FocusNode();
  String? searchQuery;
  final Map<ContentType, MusicRefreshCallback> refreshMap = {};
  final Map<ContentType, SortAndFilterController> sortAndFilterControllerMap = {};

  TabController? _tabController;

  QueueItemSource get musicScreenSource => QueueItemSource.rawId(
    type: ref.watch(finampSettingsProvider.onlyShowFavorites)
        ? QueueItemSourceType.favorites
        : QueueItemSourceType.allTracks,
    name: QueueItemSourceName(
      type: ref.watch(finampSettingsProvider.onlyShowFavorites)
          ? QueueItemSourceNameType.yourLikes
          : QueueItemSourceNameType.musicScreenTracks,
    ),
    id: "allTracks",
    library: currentLibraryPlaceholder.resolve2(ref),
  );

  void _stopSearching() {
    radioSearchFocusNode.unfocus();
    searchFocusNode.unfocus();
    setState(() {
      textEditingController.clear();
      searchQuery = null;
      isSearching = false;
    });
  }

  void _tabIndexCallback() {
    // We have to rebuild, otherwise the Action Buttons
    // in the AppBar might not get the correct current tab
    setState(() {});
  }

  void _buildTabController() {
    _tabController?.removeListener(_tabIndexCallback);
    _tabController?.dispose();

    if (widget.singleTabConfig != null) {
      _tabController = TabController(length: 1, vsync: this, initialIndex: 0);
    } else {
      final tabs = _getEnabledTabs();

      _tabController = TabController(
        length: tabs.length,
        vsync: this,
        initialIndex: widget.initialTab == null ? 0 : tabs.toList().indexOf(widget.initialTab!),
      );
    }

    _tabController!.addListener(_tabIndexCallback);
  }

  List<ContentType> _getEnabledTabs() {
    final tabs = ref
        .watch(finampSettingsProvider.tabOrder)
        .where((tab) => tab.isTab)
        .where((tab) => ref.watch(finampSettingsProvider.select((value) => value.value?.showTabs[tab])) ?? false)
        .toList();
    tabs.remove(ContentType.playlists);
    final homeIndex = tabs.indexOf(ContentType.home);
    tabs.insert(homeIndex < 0 ? 0 : homeIndex + 1, ContentType.playlists);
    return tabs;
  }

  @override
  void initState() {
    super.initState();
    musicScreenNavigationRequest.addListener(_handleNavigationRequest);
  }

  @override
  void dispose() {
    musicScreenNavigationRequest.removeListener(_handleNavigationRequest);
    _tabController?.dispose();
    textEditingController.dispose();
    radioSearchFocusNode.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }

  void _handleNavigationRequest() {
    // Single-section MusicScreens are pushed from detail pages. Their bottom
    // navigation should be handled by the main MusicScreen underneath.
    if (widget.singleTabConfig != null) return;

    final index = musicScreenNavigationRequest.value;
    if (index == null || !mounted) return;
    musicScreenNavigationRequest.value = null;

    _selectBottomNavigationDestination(index, _getEnabledTabsForNavigation());
  }

  List<ContentType> _getEnabledTabsForNavigation() {
    final tabs = ref
        .read(finampSettingsProvider.tabOrder)
        .where((tab) => tab.isTab)
        .where((tab) => ref.read(finampSettingsProvider.select((value) => value.value?.showTabs[tab])) ?? false)
        .toList();
    tabs.remove(ContentType.playlists);
    final homeIndex = tabs.indexOf(ContentType.home);
    tabs.insert(homeIndex < 0 ? 0 : homeIndex + 1, ContentType.playlists);
    return tabs;
  }

  FloatingActionButton? getFloatingActionButton(List<ContentType> sortedTabs) {
    return null;
  }

  void refreshTab(ContentType tabType) {
    refreshMap[tabType]?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_tabController == null) {
      _buildTabController();
    }
    ref.watch(FinampUserHelper.finampCurrentUserProvider);
    // Get the filtered tab or the tabs from the user's tab order,
    // and filter them to only include enabled tabs
    final sortedTabs = widget.singleTabConfig != null
        ? [
            switch (widget.singleTabConfig!.base) {
              QueuesHomeSection() => ContentType.home,
              TabsHomeSection tabSection => tabSection.contentType,
              CollectionHomeSection() => ContentType.mixed,
            },
          ]
        : _getEnabledTabs();

    if (sortedTabs.length != _tabController?.length) {
      _musicScreenLogger.info(
        "Rebuilding MusicScreen tab controller (${sortedTabs.length} != ${_tabController?.length})",
      );
      _buildTabController();
    }

    if (sortedTabs.isEmpty) {
      FinampSetters.setShowTabs(ContentType.home, true);
      // This widget should rebuild with an enabled tab on the next frame, just return empty for now.
      return SizedBox.shrink();
    }

    refreshMap[sortedTabs.elementAt(_tabController!.index)] = MusicRefreshCallback();
    final selectedBottomNavIndex = isSearching
        ? (isRadioSearching ? 1 : 2)
        : isAccountPage
        ? 4
        : sortedTabs.elementAt(_tabController!.index) == ContentType.home
        ? 0
        : 3;
    final isHomePage =
        widget.singleTabConfig == null && sortedTabs.elementAt(_tabController!.index) == ContentType.home;

    // If this setting changes, the app bar will change its preferred height, so rebuild the scaffold.
    ref.watch(finampSettingsProvider.showQuickActionsBanner);

    return PopScope(
      canPop: !isSearching,
      onPopInvokedWithResult: (popped, result) {
        if (isSearching) {
          _stopSearching();
        }
      },
      child: Scaffold(
        extendBody: false,
        appBar: isSearching || isAccountPage || isHomePage
            ? null
            : FinampMusicScreenHeader(
                singleTabConfig: widget.singleTabConfig,
                sortedTabs: sortedTabs.toList(),
                tabController: _tabController,
                onSearch: null,
                onStopSearch: _stopSearching,
                onUpdateSearchQuery: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                refreshTab: () => refreshTab(sortedTabs.elementAt(_tabController!.index)),
                textEditingController: textEditingController,
                isSearching: false,
              ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const NowPlayingBar(bottomSafeArea: false),
            FinampBottomNavigationBar(
              selectedIndex: selectedBottomNavIndex,
              onDestinationSelected: (index) {
                if (widget.singleTabConfig != null) {
                  musicScreenNavigationRequest.value = index;
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else {
                  _selectBottomNavigationDestination(index, sortedTabs.toList());
                }
              },
            ),
          ],
        ),
        drawerEnableOpenDragGesture: false,
        drawer: null,
        floatingActionButton: isSearching || isAccountPage
            ? null
            : Padding(
                padding: EdgeInsets.only(right: ref.watch(finampSettingsProvider.showFastScroller) ? 24.0 : 8.0),
                child: getFloatingActionButton(sortedTabs.toList()),
              ),
        body: Builder(
          builder: (context) {
            if (isAccountPage) return const SettingsScreen(embedded: true);
            if (isSearching) {
              if (isRadioSearching) return RadioSearchScreen(query: searchQuery?.trim() ?? '', onQueryChanged: (value) => setState(() => searchQuery = value), controller: textEditingController, focusNode: radioSearchFocusNode);
              final query = searchQuery?.trim() ?? '';
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 30, 16, 4),
                    child: SizedBox(
                      height: 40,
                      child: TextField(
                        controller: textEditingController,
                        focusNode: searchFocusNode,
                        style: Theme.of(context).textTheme.bodyMedium,
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          hintText: MaterialLocalizations.of(context).searchFieldLabel,
                          contentPadding: const EdgeInsets.symmetric(vertical: 8),
                          suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          suffixIcon: IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 18,
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              textEditingController.clear();
                              setState(() => searchQuery = '');
                            },
                          ),
                        ),
                        onChanged: (value) => setState(() => searchQuery = value),
                      ),
                    ),
                  ),
                  Expanded(
                    child: query.isEmpty
                        ? const SizedBox.shrink()
                        : ref
                              .watch(globalSearchProvider(query, includeTracks: true))
                              .when(
                                loading: () => const Center(child: CircularProgressIndicator()),
                                error: (error, stack) => Center(child: Text(error.toString())),
                                data: (items) {
                                  final results = items
                                      .where(
                                        (item) => switch (BaseItemDtoType.fromItem(item)) {
                                          BaseItemDtoType.track ||
                                          BaseItemDtoType.playlist ||
                                          BaseItemDtoType.artist ||
                                          BaseItemDtoType.album => true,
                                          _ => false,
                                        },
                                      )
                                      .toList();
                                  return ListView.builder(
                                    itemCount: results.length,
                                    itemBuilder: (context, index) {
                                      final item = results[index];
                                      if (BaseItemDtoType.fromItem(item) != BaseItemDtoType.track) {
                                        return ItemWrapper(item: item);
                                      }
                                      final leftToRightAction = ref.watch(finampSettingsProvider.itemSwipeActionLeftToRight);
                                      final rightToLeftAction = ref.watch(finampSettingsProvider.itemSwipeActionRightToLeft);
                                      final canSwipeRight = leftToRightAction != ItemSwipeActions.nothing;
                                      final canSwipeLeft = rightToLeftAction != ItemSwipeActions.nothing;
                                      return Dismissible(
                                        key: ValueKey('search-track-${item.id}'),
                                        direction: switch ((canSwipeRight, canSwipeLeft)) {
                                          (true, true) => DismissDirection.horizontal,
                                          (true, false) => DismissDirection.startToEnd,
                                          (false, true) => DismissDirection.endToStart,
                                          (false, false) => DismissDirection.none,
                                        },
                                        dismissThresholds: const {
                                          DismissDirection.startToEnd: 0.2,
                                          DismissDirection.endToStart: 0.2,
                                        },
                                        background: buildSwipeActionBackground(
                                          context: context,
                                          direction: DismissDirection.startToEnd,
                                          action: leftToRightAction,
                                        ),
                                        secondaryBackground: buildSwipeActionBackground(
                                          context: context,
                                          direction: DismissDirection.endToStart,
                                          action: rightToLeftAction,
                                        ),
                                        confirmDismiss: (direction) => onConfirmPlayableDismiss(
                                          followUpAction: direction == DismissDirection.startToEnd
                                              ? leftToRightAction
                                              : rightToLeftAction,
                                          item: Track.fromItem(item),
                                        ),
                                        child: ItemWrapper(item: item),
                                      );
                                    },
                                  );
                                },
                              ),
                  ),
                ],
              );
            }
            final child = TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              dragStartBehavior: DragStartBehavior.down,
              children: sortedTabs.map((tabType) {
                if (tabType == ContentType.home && widget.singleTabConfig == null) {
                  return HomeScreenContent(
                    refresh: refreshMap[tabType],
                    onAllSongsTap: () {
                      final tracksIndex = sortedTabs.toList().indexOf(ContentType.tracks);
                      if (tracksIndex >= 0) {
                        _tabController!.animateTo(tracksIndex);
                      }
                    },
                  );
                }
                final contentTabType = tabType == ContentType.genericArtists
                    ? ref.watch(finampSettingsProvider.defaultArtistType).tabType
                    : tabType;
                sortAndFilterControllerMap[contentTabType] ??= widget.singleTabConfig != null
                    ? SortAndFilterController(
                        startingConfig: widget.singleTabConfig!.sortConfig,
                        contentType: contentTabType,
                      )
                    : SortAndFilterController.trackSettings(contentTabType);

                FinampDisplayable? displayable;
                if (widget.singleTabConfig != null) {
                  displayable = ref.watch(resolveSectionProvider(widget.singleTabConfig!)).value;
                  // TODO precache resolved sections?  Or remove baked in item somehow?  Or save items into home screen settings?
                  if (displayable == null) {
                    return SizedBox.shrink();
                  }
                  if (displayable is FinampSortable) {
                    displayable = displayable.copyWith(
                      ref
                          .watch(resolveSortProvider(sortAndFilterControllerMap[contentTabType]!))
                          .copyWithSearch(searchQuery),
                    );
                  }
                } else {
                  displayable = MusicScreenPlayable(
                    tab: contentTabType,
                    library: currentLibraryPlaceholder,
                    source: musicScreenSource,
                    sortConfig: ref
                        .watch(resolveSortProvider(sortAndFilterControllerMap[contentTabType]!))
                        .copyWithSearch(searchQuery),
                  );
                }

                return Column(
                  children: [
                    if (displayable is FinampSortable)
                      SortAndFilterRow(
                        contentType: contentTabType,
                        controller: sortAndFilterControllerMap[contentTabType]!,
                        allowFilters: widget.allowFilters,
                      ),
                    ArtistTypeSelectionRow(
                      tabType: tabType,
                      defaultArtistType: ref.watch(finampSettingsProvider.defaultArtistType),
                      refreshTab: refreshTab,
                      singleTabConfig: widget.singleTabConfig,
                    ),
                    Expanded(
                      // Prevent track highlight background from showing on header
                      child: Material(
                        child: MusicScreenTabView(
                          refresh: refreshMap[tabType],
                          allowTrackGestures: true,
                          displayable: displayable,
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            );

            return child;
          },
        ),
      ),
    );
  }

  void _selectBottomNavigationDestination(int index, List<ContentType> sortedTabs) {
    if (index == 0) {
      _stopSearching();
      setState(() => isAccountPage = false);
      final homeIndex = sortedTabs.indexOf(ContentType.home);
      if (homeIndex >= 0) _tabController!.animateTo(homeIndex);
    } else if (index == 1) {
      if (isSearching && isRadioSearching) {
        radioSearchFocusNode.requestFocus();
        return;
      }
      _stopSearching();
      setState(() {
        isAccountPage = false;
        isSearching = true;
        isRadioSearching = true;
        searchQuery = '';
        textEditingController.clear();
      });
    } else if (index == 2) {
      if (isSearching && !isRadioSearching) {
        searchFocusNode.requestFocus();
        return;
      }
      _stopSearching();
      setState(() { isAccountPage = false; isSearching = true; isRadioSearching = false; searchQuery = ''; textEditingController.clear(); });
    } else if (index == 3) {
      _stopSearching();
      setState(() => isAccountPage = false);
      var libraryIndex = sortedTabs.indexOf(ContentType.playlists);
      if (libraryIndex < 0) libraryIndex = sortedTabs.indexOf(ContentType.albums);
      if (libraryIndex >= 0) _tabController!.animateTo(libraryIndex);
    } else {
      _stopSearching();
      setState(() => isAccountPage = true);
    }
  }
}

// This class causes a horizontal swipe to be processed even when another widget
// wins the GestureArena.
class _TransparentSwipeRecognizer extends HorizontalDragGestureRecognizer {
  _TransparentSwipeRecognizer({super.debugOwner, super.supportedDevices});

  bool wonArena = false;

  @override
  void rejectGesture(int pointer) {
    wonArena = false;
    super.acceptGesture(pointer);
  }

  @override
  void acceptGesture(int pointer) {
    wonArena = true;
    super.acceptGesture(pointer);
  }
}

// This class is a cut-down version of SimplifiedGestureDetector/GestureDetector,
// but using _TransparentSwipeRecognizer instead of HorizontalDragGestureRecognizer
// to allow both it and the TabBarView to process the same gestures.
class TransparentRightSwipeDetector extends StatefulWidget {
  const TransparentRightSwipeDetector({super.key, this.child, required this.action});

  final Widget? child;

  final void Function(bool wonArena) action;

  @override
  State<TransparentRightSwipeDetector> createState() => _TransparentRightSwipeDetectorState();
}

class _TransparentRightSwipeDetectorState extends State<TransparentRightSwipeDetector> {
  late double _devicePixelRatio;

  @override
  Widget build(BuildContext context) {
    /// Device types that scrollables should accept drag gestures from by default.
    const Set<PointerDeviceKind> supportedDevices = <PointerDeviceKind>{
      PointerDeviceKind.touch,
      PointerDeviceKind.stylus,
      PointerDeviceKind.invertedStylus,
      PointerDeviceKind.trackpad,
      // The VoiceAccess sends pointer events with unknown type when scrolling
      // scrollables.
      PointerDeviceKind.unknown,
    };

    _devicePixelRatio = MediaQuery.devicePixelRatioOf(context);

    final Map<Type, GestureRecognizerFactory> gestures = <Type, GestureRecognizerFactory>{};
    gestures[_TransparentSwipeRecognizer] = GestureRecognizerFactoryWithHandlers<_TransparentSwipeRecognizer>(
      () => _TransparentSwipeRecognizer(debugOwner: this, supportedDevices: supportedDevices),
      (_TransparentSwipeRecognizer instance) {
        instance
          ..onStart = ((details) => _onHorizontalDragStart(details, instance))
          ..onUpdate = ((details) => _onHorizontalDragUpdate(details, instance))
          ..onEnd = ((details) => _onHorizontalDragEnd(details, instance))
          ..supportedDevices = supportedDevices;
      },
    );

    return RawGestureDetector(gestures: gestures, child: widget.child);
  }

  Offset? _initialSwipeOffset;

  void _onHorizontalDragStart(DragStartDetails details, _TransparentSwipeRecognizer instance) {
    _initialSwipeOffset = details.globalPosition;
  }

  bool _isRightHorizontal(Offset finalOffset, double minValue) {
    assert(minValue <= 0);
    final initialOffset = _initialSwipeOffset;
    if (initialOffset != null) {
      final horizontalOffset = initialOffset.dx - finalOffset.dx;
      final verticalOffset = initialOffset.dy - finalOffset.dy;
      // Only trigger if swipe angle primarily horizontal
      if (horizontalOffset <= minValue && horizontalOffset.abs() > verticalOffset.abs() * 1.5) {
        return true;
      }
    }
    return false;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, _TransparentSwipeRecognizer instance) {
    if (_isRightHorizontal(details.globalPosition, -100)) {
      _initialSwipeOffset = null;
      widget.action(instance.wonArena);
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details, _TransparentSwipeRecognizer instance) {
    if (details.primaryVelocity != null && _isRightHorizontal(details.globalPosition, -10.0)) {
      final horizontalVelocity = details.velocity.pixelsPerSecond.dx;
      final verticalVelocity = details.velocity.pixelsPerSecond.dy;
      // This minimum velocity is copied from ScrollPhysics
      if (horizontalVelocity > 1.0 / (0.050 * _devicePixelRatio) &&
          horizontalVelocity.abs() > verticalVelocity.abs() * 1.5) {
        widget.action(instance.wonArena);
      }
    }
    _initialSwipeOffset = null;
  }
}
