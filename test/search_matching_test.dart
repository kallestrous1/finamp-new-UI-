import 'package:finamp/models/jellyfin_models.dart';
import 'package:finamp/services/search_matching.dart';
import 'package:flutter_test/flutter_test.dart';

final bohemianRhapsody = BaseItemDto(
  id: const BaseItemId('bohemian-rhapsody'),
  name: 'Bohemian Rhapsody',
  type: 'Audio',
  artists: ['Queen'],
  albumArtist: 'Queen',
  album: 'A Night at the Opera',
);
final queenArtist = BaseItemDto(id: const BaseItemId('queen'), name: 'Queen', type: 'MusicArtist');
final queenTrack = BaseItemDto(
  id: const BaseItemId('queen-track'),
  name: 'Somebody to Love',
  type: 'Audio',
  artists: ['Queen'],
  albumArtist: 'Queen',
);
final dontStopMeNow = BaseItemDto(
  id: const BaseItemId('dont-stop-me-now'),
  name: "Don't Stop Me Now",
  type: 'Audio',
  artists: ['Queen'],
);
final beyonceTrack = BaseItemDto(id: const BaseItemId('halo'), name: 'Halo', type: 'Audio', artists: ['Beyoncé']);

bool matches(BaseItemDto item, String query) => scoreSearchMatch(item, tokenizeSearchQuery(query)) != null;

void main() {
  group('tokenizeSearchQuery', () {
    test('splits on whitespace and punctuation, lowercases and dedupes', () {
      expect(tokenizeSearchQuery('  Bohem,  QUEEN bohem - x '), ['bohem', 'queen', 'x']);
    });

    test('strips diacritics and apostrophes', () {
      expect(tokenizeSearchQuery("Beyoncé Don't"), ['beyonce', 'dont']);
    });
  });

  group('scoreSearchMatch', () {
    test('matches part of the title combined with part of the artist', () {
      expect(matches(bohemianRhapsody, 'bohem queen'), isTrue);
      expect(matches(bohemianRhapsody, 'que rhaps'), isTrue);
    });

    test('matches title words out of order', () {
      expect(matches(bohemianRhapsody, 'rhapsody bohemian'), isTrue);
      expect(matches(bohemianRhapsody, 'rhap bohe'), isTrue);
    });

    test('matches the album name', () {
      expect(matches(bohemianRhapsody, 'opera bohemian'), isTrue);
    });

    test('rejects queries where a word matches nothing', () {
      expect(matches(bohemianRhapsody, 'bohem abba'), isFalse);
      expect(matches(queenArtist, 'bohem queen'), isFalse);
    });

    test('ignores diacritics and apostrophes', () {
      expect(matches(beyonceTrack, 'beyonce halo'), isTrue);
      expect(matches(beyonceTrack, 'Beyoncé'), isTrue);
      expect(matches(dontStopMeNow, 'dont stop'), isTrue);
      expect(matches(dontStopMeNow, "don't stop"), isTrue);
    });
  });

  group('rankSearchResults', () {
    test('drops non-matching items and ranks title matches first', () {
      final results = rankSearchResults([queenArtist, queenTrack, bohemianRhapsody], 'bohem queen');
      expect(results, [bohemianRhapsody]);
    });

    test('ranks an exact title above items that only match by artist', () {
      final results = rankSearchResults([queenTrack, bohemianRhapsody, queenArtist], 'queen');
      expect(results.first, queenArtist);
      expect(results, containsAll([queenTrack, bohemianRhapsody]));
    });

    test('ranks an in-order title match above an out-of-order one', () {
      final rhapsodyBohemian = BaseItemDto(id: const BaseItemId('other'), name: 'Rhapsody (Bohemian Mix)', type: 'Audio');
      final results = rankSearchResults([rhapsodyBohemian, bohemianRhapsody], 'bohemian rhapsody');
      expect(results, [bohemianRhapsody, rhapsodyBohemian]);
    });

    test('keeps alwaysKeep items even when they do not match', () {
      final results = rankSearchResults(
        [queenArtist, bohemianRhapsody],
        'bohem queen',
        alwaysKeep: {queenArtist.id},
      );
      expect(results, [bohemianRhapsody, queenArtist]);
    });
  });
}
