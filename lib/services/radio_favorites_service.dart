import 'dart:convert';

import 'package:finamp/models/radio_station.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/jellyfin_api_helper.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Keeps radio favorites cached locally and syncs them through Jellyfin's
/// per-user display preferences when online.
class RadioFavoritesService {
  static const maxFavorites = 30;
  static const _boxName = 'RadioStations';
  static const _preferenceId = 'usersettings';
  static const _client = 'finamp';
  static const _preferenceKey = 'finampRadioFavoritesV1';
  Future<Box<String>> _syncBox() async => Hive.isBoxOpen('RadioStationSync')
      ? Hive.box<String>('RadioStationSync')
      : Hive.openBox<String>('RadioStationSync');

  Future<Box<String>> _box() async => Hive.isBoxOpen(_boxName)
      ? Hive.box<String>(_boxName)
      : Hive.openBox<String>(_boxName);

  Future<List<RadioStation>> favorites() async {
    final box = await _box();
    return box.values.map((value) => RadioStation.fromJson(jsonDecode(value) as Map<String, dynamic>)).toList();
  }

  Future<bool> toggle(RadioStation station) async {
    final box = await _box();
    final wasFavorite = box.containsKey(station.id);
    if (!wasFavorite && box.length >= maxFavorites) return false;
    if (wasFavorite) {
      await box.delete(station.id);
    } else {
      await box.put(station.id, jsonEncode(station.toJson()));
    }
    await (await _syncBox()).put('pending', 'true');
    try {
      await _syncToServer();
    } catch (_) {
      // Keep the local change; it will be uploaded on the next sync attempt.
    }
    return true;
  }

  Future<void> sync() async {
    if (FinampSettingsHelper.finampSettings.isOffline) return;
    await _syncToServer();
  }

  Future<void> _syncToServer() async {
    final api = GetIt.instance<JellyfinApiHelper>();
    final box = await _box();
    final syncBox = await _syncBox();
    final pendingLocalChanges = syncBox.get('pending') == 'true';
    final userId = GetIt.instance<FinampUserHelper>().currentUser?.id;
    if (userId == null || FinampSettingsHelper.finampSettings.isOffline) return;
    final raw = await api.jellyfinApi.getDisplayPreferences(
      displayPreferencesId: _preferenceId, userId: userId, clientName: _client,
    );
    final preferences = Map<String, dynamic>.from(raw as Map);
    final customPrefs = Map<String, dynamic>.from((preferences['CustomPrefs'] as Map?) ?? const {});
    final encoded = customPrefs[_preferenceKey] as String?;
    final hasServerList = encoded != null;
    final serverStations = hasServerList
        ? (jsonDecode(encoded) as List<dynamic>).map((entry) => RadioStation.fromJson(entry as Map<String, dynamic>)).toList()
        : <RadioStation>[];
    final localStations = box.values.map((value) => RadioStation.fromJson(jsonDecode(value) as Map<String, dynamic>)).toList();
    final merged = <String, RadioStation>{for (final station in serverStations) station.id: station};
    if (!hasServerList) {
      for (final station in localStations) { merged.putIfAbsent(station.id, () => station); }
    }
    final stations = pendingLocalChanges ? localStations : merged.values.toList();
    await box.clear();
    for (final station in stations) { await box.put(station.id, jsonEncode(station.toJson())); }
    if (hasServerList && !pendingLocalChanges) return;
    customPrefs[_preferenceKey] = jsonEncode(stations.map((station) => station.toJson()).toList());
    preferences['CustomPrefs'] = customPrefs;
    await api.jellyfinApi.updateDisplayPreferences(
      displayPreferencesId: _preferenceId, userId: userId, clientName: _client, preferences: preferences,
    );
    await syncBox.delete('pending');
  }
}
