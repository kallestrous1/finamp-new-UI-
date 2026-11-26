import 'package:flutter/foundation.dart';

/// Carries bottom-navigation selections made on pushed detail pages back to
/// the MusicScreen underneath them.
final ValueNotifier<int?> musicScreenNavigationRequest = ValueNotifier(null);
