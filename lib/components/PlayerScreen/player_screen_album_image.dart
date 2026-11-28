import 'dart:async';
import 'dart:convert';

import 'package:finamp/components/PlayerScreen/queue_source_helper.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart' as jf;
import 'package:finamp/models/radio_station.dart';
import 'package:finamp/services/feedback_helper.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/music_player_background_task.dart';
import 'package:finamp/services/queue_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:simple_gesture_detector/simple_gesture_detector.dart';

import '../../menus/track_menu.dart';
import '../../services/current_album_image_provider.dart';
import '../../services/favorite_provider.dart';
import '../album_image.dart';

class PlayerScreenAlbumImage extends ConsumerWidget {
  const PlayerScreenAlbumImage({super.key, this.showHiddenPlayerActions = false});

  final bool showHiddenPlayerActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueService = GetIt.instance<QueueService>();
    final audioService = GetIt.instance<MusicPlayerBackgroundTask>();
    return StreamBuilder<FinampQueueInfo?>(
      stream: queueService.getQueueStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          // show loading indicator
          return const Center(child: CircularProgressIndicator());
        }
        final currentTrack = snapshot.data!.currentTrack;

        return Semantics(
          label: AppLocalizations.of(
            context,
          )!.playerAlbumArtworkTooltip(currentTrack?.item.title ?? AppLocalizations.of(context)!.unknownName),
          excludeSemantics: true, // replace child semantics with custom semantics
          container: true,
          child: GestureDetector(
            onSecondaryTapDown: (_) async {
              var queueItem = snapshot.data!.currentTrack;
              if (queueItem?.baseItem != null) {
                var inPlaylist = queueItemInPlaylist(queueItem);
                await showModalTrackMenu(
                  context: context,
                  item: queueItem!.baseItem,
                  showPlaybackControls: true,
                  showHiddenPlayerActions: showHiddenPlayerActions,
                  // show controls on player screen
                  parentItem: inPlaylist ? queueItem.source.item : null,
                );
              }
            },
            child: SimpleGestureDetector(
              //TODO replace with PageView, this is just a placeholder
              onTap: () {
                unawaited(audioService.togglePlayback());
                FeedbackHelper.feedback(FeedbackType.selection);
              },
              onDoubleTap: () {
                final currentTrack = queueService.getCurrentTrack();
                if (currentTrack?.source.type == QueueItemSourceType.radio) {
                  unawaited(_toggleRadioFavorite(currentTrack!.baseItem));
                } else if (currentTrack?.baseItem != null && !FinampSettingsHelper.finampSettings.isOffline) {
                  ref.read(isFavoriteProvider(currentTrack!.baseItem).notifier).toggleFavorite();
                }
              },
              onHorizontalSwipe: (direction) {
                if (direction == SwipeDirection.left) {
                  if (!FinampSettingsHelper.finampSettings.disableGesture) {
                    queueService.skipByOffset(1);
                    FeedbackHelper.feedback(FeedbackType.selection);
                  }
                } else if (direction == SwipeDirection.right) {
                  if (!FinampSettingsHelper.finampSettings.disableGesture) {
                    queueService.skipByOffset(-1);
                    FeedbackHelper.feedback(FeedbackType.selection);
                  }
                }
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  //print(
                  //    "control height is ${MediaQuery.sizeOf(context).height - 53.0 - constraints.maxHeight - 24}");
                  final minPadding = ref.watch(finampSettingsProvider.playerScreenCoverMinimumPadding);
                  final coverHorizontalPadding = constraints.maxWidth * ((minPadding + 2) / 100.0);
                  final progressHorizontalPadding = ((constraints.maxWidth - 260) / 4).clamp(0, 20).toDouble() + 16;
                  final horizontalPadding = coverHorizontalPadding > progressHorizontalPadding
                      ? coverHorizontalPadding
                      : progressHorizontalPadding;
                  final verticalPadding = constraints.maxHeight * ((minPadding + 2) / 100.0);
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
                    child: _radioStationArtwork(context, currentTrack),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _radioStationArtwork(BuildContext context, FinampQueueItem? currentTrack) {
    final fallback = AlbumImage(
      imageListenable: currentAlbumImageProvider,
      borderRadius: BorderRadius.circular(8.0),
      autoScale: false,
      decoration: BoxDecoration(
        boxShadow: [BoxShadow(blurRadius: 24, offset: const Offset(0, 4), color: Colors.black.withValues(alpha: 0.3))],
      ),
    );
    if (currentTrack?.source.type != QueueItemSourceType.radio || currentTrack?.baseItem == null) {
      return fallback;
    }

    return FutureBuilder<String?>(
      future: _getRadioStationImage(currentTrack!.baseItem!.id.raw),
      builder: (context, snapshot) {
        final imageUrl = snapshot.data;
        if (imageUrl == null || Uri.tryParse(imageUrl)?.hasScheme != true) return fallback;
        return AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
          ),
        );
      },
    );
  }

  Future<String?> _getRadioStationImage(String stationId) async {
    final box = Hive.isBoxOpen('RadioStationImages')
        ? Hive.box<String>('RadioStationImages')
        : await Hive.openBox<String>('RadioStationImages');
    return box.get(stationId);
  }

  Future<void> _toggleRadioFavorite(jf.BaseItemDto item) async {
    final favorites = Hive.isBoxOpen('RadioStations')
        ? Hive.box<String>('RadioStations')
        : await Hive.openBox<String>('RadioStations');
    final id = item.id.raw;
    if (favorites.containsKey(id)) {
      await favorites.delete(id);
    } else {
      final station = RadioStation(
        id: id,
        name: item.name ?? 'Radio station',
        url: item.path ?? '',
        country: item.productionLocations?.join(', '),
        tags: item.tags?.join(','),
      );
      await favorites.put(id, jsonEncode(station.toJson()));
    }
  }
}
