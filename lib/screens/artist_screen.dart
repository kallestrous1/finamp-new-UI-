import 'package:finamp/components/ArtistScreen/artist_screen_content.dart';
import 'package:finamp/components/now_playing_bar.dart';
import 'package:finamp/models/jellyfin_models.dart';
import 'package:finamp/services/finamp_user_helper.dart';
import 'package:finamp/services/music_screen_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';

class ArtistScreen extends ConsumerWidget {
  const ArtistScreen({super.key, this.widgetArtist, this.genreFilter});

  static const routeName = "/music/artist";

  /// The artist to show. Can also be provided as an argument in a named route
  final BaseItemDto? widgetArtist;

  // The genreFilter to apply
  final BaseItemDto? genreFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BaseItemDto artist = widgetArtist ?? ModalRoute.settingsOf(context)!.arguments as BaseItemDto;
    final finampUserHelper = GetIt.instance<FinampUserHelper>();

    return Scaffold(
      extendBody: true,
      body: ArtistScreenContent(
        parent: artist,
        library: finampUserHelper.currentUser?.currentView,
        genreFilter: genreFilter,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const NowPlayingBar(bottomSafeArea: false),
          NavigationBar(
            selectedIndex: 2,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
              NavigationDestination(icon: Icon(Icons.library_music_outlined), label: 'Library'),
              NavigationDestination(icon: Icon(Icons.account_circle_outlined), label: 'Account'),
            ],
            onDestinationSelected: (index) {
              musicScreenNavigationRequest.value = index;
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
