import 'package:diacritic/diacritic.dart';

import '../models/jellyfin_models.dart';

final _apostrophes = RegExp(r"['‘’`´]");
final _separators = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Lowercases [value], strips diacritics and drops apostrophes so that
/// "Beyoncé" matches "beyonce" and "Don't" matches "dont".
String normalizeForSearch(String value) => removeDiacritics(value).toLowerCase().replaceAll(_apostrophes, "");

/// Splits [query] into normalized, de-duplicated words, keeping their order.
List<String> tokenizeSearchQuery(String query) {
  final seen = <String>{};
  return normalizeForSearch(query).split(_separators).where((token) => token.isNotEmpty && seen.add(token)).toList();
}

bool _isWordChar(String char) => !_separators.hasMatch(char);

/// Whether [token] occurs in [text] at the start of a word.
bool _matchesWordStart(String text, String token) {
  var index = text.indexOf(token);
  while (index >= 0) {
    if (index == 0 || !_isWordChar(text[index - 1])) return true;
    index = text.indexOf(token, index + 1);
  }
  return false;
}

/// Scores how well [item] matches the query [tokens], or returns null when
/// any token can't be found in the item's title, artists or album.
///
/// Tokens may appear in any order and in any of those fields, so
/// "bohem queen" and "rhapsody bohemian" both match "Bohemian Rhapsody" by Queen.
int? scoreSearchMatch(BaseItemDto item, List<String> tokens) {
  if (tokens.isEmpty) return 0;

  final name = normalizeForSearch([item.name, item.originalTitle].nonNulls.join(" / "));
  final artists = normalizeForSearch([...?item.artists, ?item.albumArtist].join(" / "));
  final album = normalizeForSearch(item.album ?? "");
  final fields = [(name, 3), (artists, 2), (album, 1)];

  var score = 0;
  for (final token in tokens) {
    var best = 0;
    for (final (text, weight) in fields) {
      if (!text.contains(token)) continue;
      final fieldScore = weight * 2 + (_matchesWordStart(text, token) ? 1 : 0);
      if (fieldScore > best) best = fieldScore;
    }
    if (best == 0) return null;
    score += best;
  }

  // Reward titles that contain the query as typed, in order.
  final nameKey = tokenizeSearchQuery(item.name ?? "").join(" ");
  final queryKey = tokens.join(" ");
  if (nameKey == queryKey) {
    score += 20;
  } else if (nameKey.contains(queryKey)) {
    score += 10;
  }
  return score;
}

/// Filters [items] down to those matching every word of [query] and sorts
/// them best match first. Ties keep their incoming order.
///
/// Items whose id is in [alwaysKeep] are never filtered out (e.g. results the
/// server matched on fields we can't see), they just sort last if they don't match.
List<BaseItemDto> rankSearchResults(
  Iterable<BaseItemDto> items,
  String query, {
  Set<BaseItemId> alwaysKeep = const {},
}) {
  final tokens = tokenizeSearchQuery(query);
  final scored = <(BaseItemDto, int)>[];
  for (final item in items) {
    final score = scoreSearchMatch(item, tokens);
    if (score != null) {
      scored.add((item, score));
    } else if (alwaysKeep.contains(item.id)) {
      scored.add((item, 0));
    }
  }
  // List.sort isn't guaranteed stable, so break ties on the original position.
  final indexed = scored.indexed.toList()
    ..sort((a, b) {
      final byScore = b.$2.$2.compareTo(a.$2.$2);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  return indexed.map((entry) => entry.$2.$1).toList();
}
