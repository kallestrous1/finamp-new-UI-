import 'dart:async';
import 'dart:io';

import 'package:finamp/components/MusicScreen/item_wrapper.dart';
import 'package:finamp/components/finamp_app_bar_back_button.dart';
import 'package:finamp/extensions/color_extensions.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/menus/components/icon_button_with_semantics.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/music_models.dart';
import 'package:finamp/screens/downloads_screen.dart';
import 'package:finamp/screens/quick_settings_screen.dart';
import 'package:finamp/screens/settings_screen.dart';
import 'package:finamp/screens/tabs_settings_screen.dart';
import 'package:finamp/services/downloads_service.dart';
import 'package:finamp/services/feedback_helper.dart';
import 'package:finamp/services/item_by_id_provider.dart';
import 'package:finamp/services/music_providers.dart';
import 'package:finamp/utils/platform_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:get_it/get_it.dart';

import '../../extensions/localizations.dart';
import '../../menus/home_section_menu.dart';
import '../../screens/album_screen.dart';
import '../../screens/artist_screen.dart';
import '../../screens/genre_screen.dart';

class FinampMusicScreenHeader extends ConsumerWidget implements PreferredSizeWidget {
  final List<ContentType> sortedTabs;
  final TabController? tabController;
  final VoidCallback? onSearch;
  final VoidCallback? onStopSearch;
  final TextEditingController textEditingController;
  final bool isSearching;
  final void Function(String)? onUpdateSearchQuery;
  final void Function() refreshTab;
  final HomeScreenSectionConfiguration? singleTabConfig;

  FinampMusicScreenHeader({
    super.key,
    required this.sortedTabs,
    required this.tabController,
    required this.textEditingController,
    required this.isSearching,
    required this.refreshTab,
    this.onSearch,
    this.onStopSearch,
    this.onUpdateSearchQuery,
    this.singleTabConfig,
  });

  bool get backButtonInsteadOfTabs => singleTabConfig != null;

  double get _upperToolbarHeight =>
      backButtonInsteadOfTabs || (Platform.isLinux || Platform.isWindows || Platform.isMacOS)
          ? kToolbarHeight
          : kToolbarHeight - 55;

  @override
  Size get preferredSize => Size.fromHeight(
    _upperToolbarHeight +
        ((Platform.isLinux || Platform.isWindows || Platform.isMacOS) ? 12.0 : 0) +
        (backButtonInsteadOfTabs ? 0 : 42),
  ); // Standard height

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Timer? debounce;

    final activeTabBackgroundColor = ColorScheme.of(context).primaryContainer;
    final inactiveTabBackgroundColor = ColorScheme.of(context).surface;
    Color activeTabTextColor = AtContrast.getContrastiveTintedTextColor(onBackground: activeTabBackgroundColor);
    Color inactiveTabTextColor = AtContrast.getContrastiveTintedTextColor(onBackground: inactiveTabBackgroundColor);
    final libraryTabs = sortedTabs.where((tabType) => tabType != ContentType.home).toList();
    if (libraryTabs.remove(ContentType.playlists)) {
      libraryTabs.insert(0, ContentType.playlists);
    }
    final isSingleTrackSection =
        singleTabConfig?.base is TabsHomeSection &&
        (singleTabConfig!.base as TabsHomeSection).contentType == ContentType.tracks;

    void openMenu() async {
      final config = singleTabConfig;
      if (config != null) {
        FinampDisplayable playable = await GetIt.instance<ProviderContainer>().read(
          resolveSectionProvider(config).future,
        );
        if (!context.mounted) return;
        switch (playable) {
          case FinampPlayableDto itemPlayable:
            openItemMenu(context: context, item: itemPlayable.item);
          case _:
            await showModalHomeSectionMenu(context: context, section: config);
        }
      } else {
        FeedbackHelper.feedback(FeedbackType.light);
        Scaffold.of(context).openDrawer();
        //await showFinampMainMenu(context: context);
      }
    }

    return Column(
      spacing: 5.0,
      children: [
        SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 14.0,
              right: 6.0,
              top: (Platform.isLinux || Platform.isWindows || Platform.isMacOS) ? 9.0 : 0.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.max,
              children: [
                if (backButtonInsteadOfTabs)
                  SizedBox(
                    width: _upperToolbarHeight + 6,
                    height: _upperToolbarHeight,
                    child: FinampAppBarBackButton(),
                  ),
                if (isSingleTrackSection && singleTabConfig?.customSectionTitle != null)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(
                        '${singleTabConfig!.customSectionTitle} ${context.l10n.tracks}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                if (isSearching) ...[
                  Expanded(
                    child: TextField(
                      controller: textEditingController,
                      autocorrect: false, // avoid autocorrect
                      enableSuggestions: true, // keep suggestions which can be manually selected
                      autofocus: true,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) {
                        if (debounce?.isActive ?? false) debounce!.cancel();
                        debounce = Timer(const Duration(milliseconds: 400), () {
                          onUpdateSearchQuery?.call(value);
                        });
                      },
                      onSubmitted: (value) => onUpdateSearchQuery?.call(value),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: MaterialLocalizations.of(context).searchFieldLabel,
                        contentPadding: EdgeInsets.only(left: 4.0, top: 8.0, bottom: 8.0),
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButtonWithSemantics(
                    icon: TablerIcons.x,
                    label: AppLocalizations.of(context)!.clear,
                    onPressed: () {
                      onStopSearch?.call();
                    },
                    visualDensity: VisualDensity(horizontal: 0, vertical: -4),
                  ),
                ] else ...[
                  if (!Platform.isIOS && !Platform.isAndroid)
                    IconButtonWithSemantics(
                      label: context.l10n.refresh,
                      icon: TablerIcons.refresh,
                      iconSize: 28.0,
                      onPressed: () {
                        refreshTab();
                      },
                    ),
                  if (onSearch != null && (singleTabConfig == null || singleTabConfig?.base is TabsHomeSection))
                    IconButtonWithSemantics(
                      label: context.l10n.search,
                      icon: TablerIcons.search,
                      iconSize: 28.0,
                      onPressed: () {
                        if (onSearch != null) {
                          onSearch!();
                        }
                      },
                    ),
                  if (singleTabConfig?.base case CollectionHomeSection collection)
                    IconButtonWithSemantics(
                      label: singleTabConfig!.getTitle(context.l10n),
                      icon: TablerIcons.external_link,
                      iconSize: 28.0,
                      onPressed: () async {
                        final item = await ref.read(itemByIdProvider(collection.itemId).future);
                        if (item == null || !context.mounted) return;
                        if (BaseItemDtoType.fromItem(item) == BaseItemDtoType.track) {
                          return;
                        } else if (BaseItemDtoType.fromItem(item) == BaseItemDtoType.collection) {
                          // nop, we're already there
                          return;
                        }
                        await Navigator.pushNamed(context, switch (BaseItemDtoType.fromItem(item)) {
                          BaseItemDtoType.album => AlbumScreen.routeName,
                          BaseItemDtoType.playlist => AlbumScreen.routeName,
                          BaseItemDtoType.genre => GenreScreen.routeName,
                          BaseItemDtoType.artist => ArtistScreen.routeName,
                          _ => AlbumScreen.routeName,
                        }, arguments: item);
                      },
                    ),
                ],
                Builder(
                  builder: (context) => MediaQuery.widthOf(context) > 600
                      ? IconButtonWithSemantics(
                          label: context.l10n.settings,
                          icon: TablerIcons.settings,
                          iconSize: 28.0,
                          onPressed: () => Navigator.pushNamed(context, SettingsScreen.routeName),
                        )
                      : SizedBox.shrink(),
                ),
                if (singleTabConfig != null)
                  IconButtonWithSemantics(
                    label: context.l10n.globalMenu,
                    icon: TablerIcons.dots,
                    iconSize: 28.0,
                    onPressed: openMenu,
                    onLongPress: singleTabConfig != null
                        ? null
                        : () {
                            Navigator.pushNamed(context, SettingsScreen.routeName);
                          },
                  ),
              ],
            ),
          ),
        ),
        if (!backButtonInsteadOfTabs)
          Padding(
            padding: const EdgeInsets.only(top: 4.0, left: 10.0, right: 6.0),
            child: SizedBox(
              height: 32.0,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: libraryTabs.map((tabType) {
                    final tabIndex = sortedTabs.indexOf(tabType);
                    final isSelected = tabController?.index == tabIndex;
                    final textStyle = TextTheme.of(
                      context,
                    ).bodyMedium!.copyWith(color: isSelected ? activeTabTextColor : inactiveTabTextColor);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Material(
                        color: isSelected ? activeTabBackgroundColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(8.0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8.0),
                          onTap: () => tabController?.animateTo(tabIndex),
                          onLongPress: () => Navigator.pushNamed(context, TabsSettingsScreen.routeName),
                          onSecondaryTap: () => Navigator.pushNamed(context, TabsSettingsScreen.routeName),
                          child: Container(
                            height: 32.0,
                            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
                            constraints: const BoxConstraints(minWidth: 50),
                            alignment: Alignment.center,
                            child: Text(tabType.toLocalisedString(context.l10n), style: textStyle),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final isDownloadingOrSyncingPollingProvider = Provider((Ref ref) {
  final downloadsService = GetIt.instance<DownloadsService>();
  // Schedule this provider to be re-polled in 4 seconds
  Timer(Duration(seconds: 4), ref.invalidateSelf);
  // TODO do we want to show downloading separate from syncing?
  return downloadsService.syncBuffer.isRunning ||
      downloadsService.deleteBuffer.isRunning ||
      downloadsService.downloadTaskQueue.isRunning;
});

// Potential drawer button shape.  Currently unused.
class DrawerOpenBorder extends ShapeBorder {
  const DrawerOpenBorder({required this.leftOffset});

  final double leftOffset;

  final double verticalOverdraw = 5.0;
  // TODO we only have this space on desktop
  final double leftEdgeHeight = 15.0;
  final double horizontalOverdraw = 5.0;
  final double curveTune1 = -6;
  double get curveTune2 => curveTune1 * leftEdgeHeight / 18.0;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    //return Path()
    //..addOval(rect.inflate(5))
    //..addRRect(RRect.fromRectAndRadius(rect.inflate(5), Radius.circular(10)))
    //..close();
    final r1 = Rect.fromLTRB(
      rect.left - leftOffset,
      rect.top - leftEdgeHeight,
      rect.left - leftOffset + leftEdgeHeight,
      rect.bottom + leftEdgeHeight,
    );
    final r2 = Rect.fromLTRB(
      rect.left - leftOffset,
      rect.top - verticalOverdraw,
      rect.left - leftOffset + leftEdgeHeight,
      rect.bottom + verticalOverdraw,
    );
    final r3 = Rect.fromLTRB(
      rect.center.dx + horizontalOverdraw,
      rect.top - verticalOverdraw,
      rect.right + horizontalOverdraw,
      rect.bottom + verticalOverdraw,
    );
    return Path()
      ..moveTo(r1.topLeft.dx, r1.topLeft.dy)
      ..cubicToPoints(r2.topLeft + Offset(0, curveTune2), r2.topLeft + Offset(-curveTune2, 0), r2.topRight)
      ..lineToPoint(r3.topLeft)
      ..cubicToPoints(r3.topRight + Offset(curveTune1, 0), r3.topRight + Offset(0, -curveTune1), r3.centerRight)
      ..cubicToPoints(r3.bottomRight + Offset(0, curveTune1), r3.bottomRight + Offset(curveTune1, 0), r3.bottomLeft)
      ..lineToPoint(r2.bottomRight)
      ..cubicToPoints(r2.bottomLeft + Offset(-curveTune2, 0), r2.bottomLeft + Offset(0, -curveTune2), r1.bottomLeft)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

extension on Path {
  void cubicToPoints(Offset p1, Offset p2, Offset p3) => cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);
  void lineToPoint(Offset p1) => lineTo(p1.dx, p1.dy);
}

