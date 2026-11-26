import 'package:finamp/models/finamp_models.dart';
import 'package:flutter/widgets.dart';

/// Kept as a no-op so existing screen composition does not need a separate
/// artist-type branch. Artist lists use performing artists consistently.
class ArtistTypeSelectionRow extends StatelessWidget {
  const ArtistTypeSelectionRow({
    super.key,
    required this.tabType,
    required this.defaultArtistType,
    required this.refreshTab,
    this.singleTabConfig,
  });

  final ContentType tabType;
  final ArtistType defaultArtistType;
  final void Function(ContentType) refreshTab;
  final HomeScreenSectionConfiguration? singleTabConfig;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
