import 'dart:convert';

import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:finamp/services/jellyfin_api_helper.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Syncs the user's pinned Home item IDs through Jellyfin display preferences.
class PinnedItemsSyncService {
  static const maxPinnedItems = 10;
  static const _preferenceId = 'usersettings';
  static const _client = 'finamp';
  static const _preferenceKey = 'finampPinnedHomeItemIdsV1';
  static const _dirtyKey = 'pinnedHomeItemsPending';

  static PinnedItemsSyncService get instance {
    final getIt = GetIt.instance;
    if (!getIt.isRegistered<PinnedItemsSyncService>()) {
      getIt.registerSingleton(PinnedItemsSyncService());
    }
    return getIt<PinnedItemsSyncService>();
  }

  Future<Box<String>> _syncBox() async => Hive.isBoxOpen('RadioStationSync')
      ? Hive.box<String>('RadioStationSync')
      : Hive.openBox<String>('RadioStationSync');

  Future<bool> toggle(String itemId) async {
    final ids = [...?FinampSettingsHelper.finampSettings.pinnedHomeItemIds];
    if (ids.contains(itemId)) {
      ids.remove(itemId);
    } else {
      if (ids.length >= maxPinnedItems) return false;
      ids.insert(0, itemId);
    }
    FinampSetters.setPinnedHomeItemIds(ids);
    await (await _syncBox()).put(_dirtyKey, 'true');
    try {
      await sync();
    } catch (_) {
      // Keep the local change and retry on reconnect.
    }
    return true;
  }

  Future<void> sync() async {
    if (FinampSettingsHelper.finampSettings.isOffline) return;
    final userId = GetIt.instance<FinampUserHelper>().currentUser?.id;
    if (userId == null) return;
    final syncBox = await _syncBox();
    final dirty = syncBox.get(_dirtyKey) == 'true';
    final api = GetIt.instance<JellyfinApiHelper>().jellyfinApi;
    final raw = await api.getDisplayPreferences(
      displayPreferencesId: _preferenceId, userId: userId, clientName: _client,
    );
    final preferences = Map<String, dynamic>.from(raw as Map);
    final customPrefs = Map<String, dynamic>.from((preferences['CustomPrefs'] as Map?) ?? const {});
    final encoded = customPrefs[_preferenceKey] as String?;
    final hasServerList = encoded != null;
    final serverIds = hasServerList ? (jsonDecode(encoded) as List<dynamic>).cast<String>() : <String>[];
    final localIds = [...?FinampSettingsHelper.finampSettings.pinnedHomeItemIds];

    if (dirty) {
      // Local edits made offline are authoritative when they reconnect.
      customPrefs[_preferenceKey] = jsonEncode(localIds);
      preferences['CustomPrefs'] = customPrefs;
      await api.updateDisplayPreferences(
        displayPreferencesId: _preferenceId, userId: userId, clientName: _client, preferences: preferences,
      );
      await syncBox.delete(_dirtyKey);
      return;
    }

    if (!hasServerList) {
      final merged = <String>[...serverIds, ...localIds.where((id) => !serverIds.contains(id))];
      FinampSetters.setPinnedHomeItemIds(merged);
      customPrefs[_preferenceKey] = jsonEncode(merged);
      preferences['CustomPrefs'] = customPrefs;
      await api.updateDisplayPreferences(
        displayPreferencesId: _preferenceId, userId: userId, clientName: _client, preferences: preferences,
      );
    } else if (jsonEncode(localIds) != jsonEncode(serverIds)) {
      FinampSetters.setPinnedHomeItemIds(serverIds);
    }
  }
}
