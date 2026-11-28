import 'package:finamp/components/PlayerScreen/artist_chip.dart';
import 'package:finamp/components/AlbumScreen/download_button.dart';
import 'package:finamp/components/favorite_button.dart';
import 'package:finamp/screens/add_songs_to_playlist_screen.dart';
import 'package:finamp/extensions/localizations.dart';
import 'package:finamp/components/album_image.dart';
import 'package:finamp/components/MusicScreen/item_wrapper.dart';
import 'package:finamp/components/MusicScreen/sort_and_filter_row.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart';
import 'package:finamp/services/queue_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';

enum AlbumMenuItems {
  addFavorite,
  removeFavorite,
  addToMixList,
  removeFromMixList,
  playNext,
  addToNextUp,
  shuffleNext,
  shuffleToNextUp,
  addToQueue,
  shuffleToQueue,
}

class AlbumScreenContentFlexibleSpaceBar extends ConsumerWidget {
  const AlbumScreenContentFlexibleSpaceBar({
    super.key,
    required this.parentItem,
    required this.items,
    required this.controller,
  });

  final BaseItemDto parentItem;
  final List<BaseItemDto>? items;
  final SortAndFilterController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FlexibleSpaceBar(
      background: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: SizedBox(height: 210, width: 210, child: AlbumImage(item: parentItem, tapToZoom: true))),
                const SizedBox(height: 8),
                Text(
                  parentItem.name ?? context.l10n.unknownName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).iconTheme.color,
                  ),
                ),
                if (BaseItemDtoType.fromItem(parentItem) == BaseItemDtoType.playlist)
                  Text(
                    context.l10n.playlists,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).iconTheme.color),
                  )
                else
                  ArtistChips(
                    baseItem: parentItem,
                    artistType: ArtistType.albumArtist,
                    backgroundColor: Colors.transparent,
                  ),
                const SizedBox(height: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Theme(
                      data: Theme.of(context).copyWith(
                        iconButtonTheme: IconButtonThemeData(
                          style: IconButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(44, 48),
                            visualDensity: const VisualDensity(horizontal: -2),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                    FavoriteButton(
                      item: parentItem,
                      color: Theme.of(context).iconTheme.color,
                      visualDensity: VisualDensity.compact,
                    ),
                    DownloadButton(
                      item: DownloadStub.fromItem(type: DownloadItemType.collection, item: parentItem),
                      children: items,
                    ),
                    IconButton(
                      icon: const Icon(Icons.more_horiz),
                      onPressed: () => openItemMenu(context: context, item: parentItem),
                    ),
                    const Spacer(),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.greenAccent.shade400,
                        foregroundColor: Colors.black,
                        iconSize: 30,
                      ),
                      icon: const Icon(Icons.play_arrow),
                      onPressed: (items == null || items!.isEmpty)
                          ? null
                          : () => GetIt.instance<QueueService>().startPlayback(
                              items: items!,
                              source: QueueItemSource.fromBaseItem(parentItem),
                              order: FinampPlaybackOrder.linear,
                            ),
                    ),
                        ],
                      ),
                    ),
                    if (BaseItemDtoType.fromItem(parentItem) == BaseItemDtoType.playlist)
                      Padding(
                        padding: const EdgeInsets.only(left: 2),
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary),
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => AddSongsToPlaylistScreen(playlist: parentItem),
                          )),
                          icon: const Icon(Icons.add),
                          label: const Text('Add songs'),
                        ),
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
