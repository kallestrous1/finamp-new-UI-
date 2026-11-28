import 'package:finamp/components/AddToPlaylistScreen/add_to_playlist_button.dart';
import 'package:finamp/components/PlayerScreen/artist_chip.dart';
import 'package:finamp/extensions/text_scaler.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/models/jellyfin_models.dart' as jellyfin_models;
import 'package:finamp/screens/player_screen.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:finamp/services/music_player_background_task.dart';
import 'package:finamp/services/queue_service.dart';
import 'package:finamp/services/scrolling_text_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';

class TrackNameContent extends ConsumerWidget {
  const TrackNameContent(this.controller, {super.key});

  final PlayerHideableController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(QueueService.queueProvider);

    if (queue?.currentTrack == null) {
      return const CircularProgressIndicator();
    }
    final currentTrack = queue!.currentTrack!;

    final jellyfin_models.BaseItemDto trackBaseItemDto = currentTrack.baseItem;

    Widget getContent(BoxConstraints constraints, double padding) => Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: constraints.maxWidth - padding,
          child: Semantics.fromProperties(
            properties: SemanticsProperties(
              label: "${currentTrack.item.title} (${AppLocalizations.of(context)!.title})",
            ),
            excludeSemantics: true,
            container: true,
            child: StreamBuilder<String?>(
              stream: GetIt.instance<MusicPlayerBackgroundTask>().radioTrackTitleStream,
              builder: (context, radioTitleSnapshot) => Consumer(
              builder: (context, ref, _) {
                final text = currentTrack.source.type == QueueItemSourceType.radio
                    ? radioTitleSnapshot.data ?? currentTrack.item.title
                    : currentTrack.item.title;
                final isTwoLineMode = controller.shouldShow(PlayerHideable.twoLineTitle);

                final textStyle = TextStyle(
                  fontSize: 24,
                  height: 1.2,
                  fontWeight: Theme.brightnessOf(context) == Brightness.light ? FontWeight.w500 : FontWeight.w500,
                );

                final textSpan = TextSpan(text: text, style: textStyle);
                final textPainter = TextPainter(
                  text: textSpan,
                  textDirection: TextDirection.ltr,
                  maxLines: isTwoLineMode ? 2 : 1,
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout(maxWidth: constraints.maxWidth - padding);

                final wouldOverflow = textPainter.didExceedMaxLines;
                textPainter.dispose();

                // Setting controls preference between marquee and two line clipped title.  If we only have one
                // line, always marquee.  TODO add another setting to disable this?
                if (wouldOverflow &&
                    (ref.watch(finampSettingsProvider.preferMarqueeOverOverflowingTwoLine) || !isTwoLineMode)) {
                  return SizedBox(
                    width: 280,
                    height: 30 + MediaQuery.textScalerOf(context).heightAdjustment(18, heightFactor: 1.2),
                    child: ScrollingTextHelper(
                      id: ValueKey(currentTrack.item.id),
                      text: text,
                      style: textStyle,
                    alignment: TextAlign.left,
                    ),
                  );
                } else if (isTwoLineMode) {
                  return SizedBox(
                    height: 46 + 2 * MediaQuery.textScalerOf(context).heightAdjustment(18, heightFactor: 1.2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        text,
                        style: textStyle,
                        textAlign: TextAlign.left,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  );
                } else {
                  return Text(
                    text,
                    style: textStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.left,
                  );
                }
              },
            ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: ArtistChips(
                baseItem: trackBaseItemDto,
                backgroundColor: Colors.transparent,
                showImages: false,
                horizontalPadding: 0,
              ),
            ),
            AddToPlaylistButton(item: trackBaseItemDto, queueItem: currentTrack),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        double padding = ((constraints.maxWidth - 260) / 4).clamp(0, 20) + 16;
        return Padding(
          padding: EdgeInsets.only(left: padding, right: padding, bottom: 4.0),
          child: getContent(constraints, padding),
        );
      },
    );
  }
}
