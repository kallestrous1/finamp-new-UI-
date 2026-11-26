import 'package:finamp/components/finamp_app_bar_back_button.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:finamp/models/finamp_models.dart';
import 'package:finamp/services/finamp_settings_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/LayoutSettingsScreen/TabsSettingsScreen/hide_tab_toggle.dart';

class TabsSettingsScreen extends ConsumerWidget {
  const TabsSettingsScreen({super.key});

  static const routeName = "/settings/tabs";

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storedTabOrder = ref.watch(finampSettingsProvider.tabOrder).where((x) => x.isTab).toList();

    // Reset tab order if something funny is going on
    if (storedTabOrder.length != DefaultSettings.tabOrder.length ||
        storedTabOrder.toSet().length != DefaultSettings.tabOrder.length) {
      FinampSetters.setTabOrder(DefaultSettings.tabOrder);
    }
    final tabOrder = storedTabOrder.where((tab) => tab != ContentType.home).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.tabs),
        leading: FinampAppBarBackButton(),
        actions: [
          FinampSettingsHelper.makeSettingsResetButtonWithDialog(context, FinampSettingsHelper.resetTabsSettings),
        ],
      ),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 200.0),
        buildDefaultDragHandles: false,
        itemCount: tabOrder.length,
        itemBuilder: (context, index) {
          return HideTabToggle(tabContentType: tabOrder[index], key: ValueKey(tabOrder[index]), index: index);
        },
        onReorderItem: (oldIndex, newIndex) {
          var currentTabOrder = List.of(tabOrder);

          // move all values below newIndex down by one
          final oldTab = currentTabOrder.removeAt(oldIndex);
          currentTabOrder.insert(newIndex, oldTab);
          final reorderedTabOrder = List<ContentType>.of(currentTabOrder);
          reorderedTabOrder.insert(storedTabOrder.indexOf(ContentType.home).clamp(0, reorderedTabOrder.length), ContentType.home);
          FinampSetters.setTabOrder(reorderedTabOrder);
        },
      ),
    );
  }
}
