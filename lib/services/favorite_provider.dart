import 'dart:convert';

import 'package:finamp/services/music_player_background_task.dart';
import 'package:finamp/services/queue_service.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/global_snackbar.dart';
import '../models/jellyfin_models.dart';
import '../models/radio_station.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'downloads_service.dart';
import 'feedback_helper.dart';
import 'finamp_settings_helper.dart';
import 'radio_favorites_service.dart';
import 'jellyfin_api_helper.dart';

part 'favorite_provider.g.dart';

@riverpod
class IsFavorite extends _$IsFavorite {
  bool _changed = false;
  Future<void>? _initializing;

  bool get _isRadioItem =>
      RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
          .hasMatch(item?.id.raw ?? '');

  bool _localRadioFavorite() {
    final id = item!.id.raw;
    return Hive.isBoxOpen('RadioStations') && Hive.box<String>('RadioStations').containsKey(id);
  }

  @override
  bool build(BaseItemDto? item) {
    if (item == null) {
      return false;
    }
    if (_isRadioItem) return _localRadioFavorite();
    ref.listen(finampSettingsProvider.isOffline, (_, value) {
      if (!_changed && value == false) {
        // If we have not had updateFavorite run and are moving from offline to
        // online, invalidate to fetch latest data from server.
        ref.invalidateSelf();
      }
    });

    if ((item.finampOffline ?? false) || item.userData?.isFavorite == null) {
      if (!FinampSettingsHelper.finampSettings.isOffline) {
        // Fetch the latest value from the server to replace the request's default value
        // as soon as possible.
        _initializing = Future.sync(() async {
          try {
            final jellyfinApiHelper = GetIt.instance<JellyfinApiHelper>();
            var newItem = await jellyfinApiHelper.getItemById(item.id);
            if (!_changed) {
              state = newItem.userData?.isFavorite ?? false;
            }
          } catch (e) {
            GlobalSnackbar.error(e);
          }
        });
      }
      // The favorites status in offline items is unreliable, use isFavorite instead
      // if possible.
      return GetIt.instance<DownloadsService>().isFavorite(item) ?? item.userData?.isFavorite ?? false;
    } else {
      return item.userData?.isFavorite ?? false;
    }
  }

  bool updateFavorite(bool isFavorite) {
    assert(item != null);
    if (_isRadioItem) {
      ref.keepAlive();
      _changed = true;
      state = isFavorite;
      Future.sync(() async {
        try {
          if (isFavorite) {
            final value = await Hive.box<String>('RadioStations').get(item!.id.raw);
            if (value == null) {
              final changed = await GetIt.instance<RadioFavoritesService>().toggle(RadioStation(
                id: item!.id.raw, name: item!.name ?? 'Radio station', url: item!.path ?? '',
                country: item!.productionLocations?.join(', '), tags: item!.tags?.join(','),
              ));
              if (!changed) {
                state = false;
                GlobalSnackbar.message((_) => 'You can save up to 30 radio stations.');
                return;
              }
            }
          } else {
            final box = Hive.box<String>('RadioStations');
            final json = box.get(item!.id.raw);
            if (json != null) await GetIt.instance<RadioFavoritesService>().toggle(RadioStation.fromJson(jsonDecode(json) as Map<String, dynamic>));
          }
          FeedbackHelper.feedback(FeedbackType.heavy);
        } catch (error) {
          state = !isFavorite;
          GlobalSnackbar.error(error);
        }
      });
      return state;
    }
    final isOffline = FinampSettingsHelper.finampSettings.isOffline;
    final jellyfinApiHelper = GetIt.instance<JellyfinApiHelper>();
    final audioHandler = GetIt.instance<MusicPlayerBackgroundTask>();
    final queueService = GetIt.instance<QueueService>();
    if (isOffline) {
      FeedbackHelper.feedback(FeedbackType.error);
      GlobalSnackbar.message((context) => AppLocalizations.of(context)!.notAvailableInOfflineMode);
      return state;
    }

    var oldState = state;
    // Once the favorite has been toggled, any existing BaseItemDtos may be out
    // of date, so we can never safely re-create the widget from a DefaultValue
    // and must keep it alive.
    ref.keepAlive();
    _changed = true;

    Future.sync(() async {
      try {
        UserItemDataDto newUserData;
        if (isFavorite) {
          newUserData = await jellyfinApiHelper.addFavorite(item!.id);
        } else {
          newUserData = await jellyfinApiHelper.removeFavorite(item!.id);
        }
        state = newUserData.isFavorite;

        FeedbackHelper.feedback(FeedbackType.heavy);
      } catch (e) {
        state = oldState;
        GlobalSnackbar.error(e);
      }
    });
    state = isFavorite;
    // If the current track is the one being toggled, update the playback state (and media notification)
    if (item!.id == queueService.getCurrentTrack()?.baseItem.id) {
      audioHandler.refreshPlaybackStateAndMediaNotification();
    }
    return state;
  }

  void updateState(bool isFavorite) {
    if (state != isFavorite) {
      // cache new state to override existing BaseItemDto data from queue
      _changed = true;
      ref.keepAlive();
    }
    state = isFavorite;
  }

  void toggleFavorite() async {
    if (_initializing != null) {
      await _initializing;
    }
    updateFavorite(!state);
  }
}


