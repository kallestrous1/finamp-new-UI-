import 'package:finamp/components/Buttons/simple_button.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'queue_list.dart';

class QueueButton extends ConsumerWidget {
  const QueueButton({super.key, this.showText = true});

  final bool showText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SimpleButton(
      text: AppLocalizations.of(context)!.queue,
      icon: TablerIcons.playlist,
      iconColor: Theme.of(context).colorScheme.onSurface,
      showText: showText,
      onPressed: () {
        showQueueBottomSheet(context, ref);
      },
    );
  }
}
