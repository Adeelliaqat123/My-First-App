import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../models/exchange_rates.dart';
import '../services/app_settings.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import 'notifications_screen.dart';
import 'offline_sync_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});
  final DemoStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, AppSettings.instance]),
    builder: (context, _) => Scaffold(
      appBar: referenceAppBar('Settings'),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ReferenceLabel('APPEARANCE'),
            ReferencePanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Theme',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                    ],
                    selected: {AppSettings.instance.themeMode},
                    onSelectionChanged: (modes) =>
                        AppSettings.instance.setThemeMode(modes.first),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Applies immediately and is saved on this device.',
                    style: TextStyle(fontSize: 10, color: AndazColors.muted),
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Text size',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<AppTextSize>(
                    segments: [
                      for (final size in AppTextSize.values)
                        ButtonSegment(value: size, label: Text(size.label)),
                    ],
                    selected: {AppSettings.instance.textSize},
                    onSelectionChanged: (sizes) =>
                        AppSettings.instance.setTextSize(sizes.first),
                  ),
                  const Divider(height: 28),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Language',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: const Text(
                      'English',
                      style: TextStyle(fontSize: 12),
                    ),
                    onTap: () => previewMessage(
                      context,
                      'English is the available language.',
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Show prices also in',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Live exchange rates · open.er-api.com',
                      style: TextStyle(fontSize: 10),
                    ),
                    trailing: DropdownButton<String>(
                      value: AppSettings.instance.secondCurrency ?? 'OFF',
                      underline: const SizedBox.shrink(),
                      items: [...supportedCurrencies.keys, 'OFF']
                          .map(
                            (code) => DropdownMenuItem(
                              value: code,
                              child: Text(
                                code == 'OFF' ? 'Off' : code,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (code) => AppSettings.instance
                          .setSecondCurrency(code == 'OFF' ? null : code),
                    ),
                  ),
                ],
              ),
            ),
            const ReferenceLabel('NOTIFICATIONS'),
            ReferencePanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text(
                      'Push notifications',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Saved on this device · Push delivery is not connected yet',
                      style: TextStyle(fontSize: 10),
                    ),
                    value: store.notificationsEnabled,
                    onChanged: store.setNotifications,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text(
                      'Order updates',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: store.orderUpdatesEnabled,
                    onChanged: store.setOrderUpdates,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text(
                      'Offers & collections',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: store.offersEnabled,
                    onChanged: store.setOffers,
                  ),
                ],
              ),
            ),
            const ReferenceLabel('DATA & STORAGE'),
            ReferencePanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.cloud_sync_outlined),
                    title: const Text(
                      'Offline & sync',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: const Text(
                      'Explore simulated connection states',
                      style: TextStyle(fontSize: 10),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        openScreen(context, OfflineSyncScreen(store: store)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text(
                      'Search history',
                      style: TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      '${store.recentSearches.length} session searches',
                      style: const TextStyle(fontSize: 10),
                    ),
                    trailing: TextButton(
                      onPressed: () {
                        for (final s in List<String>.of(store.recentSearches)) {
                          store.removeSearch(s);
                        }
                        previewMessage(
                          context,
                          'Session search history cleared.',
                        );
                      },
                      child: const Text('Clear'),
                    ),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    title: Text('Version', style: TextStyle(fontSize: 13)),
                    trailing: Text('1.0.0', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => showSavedAddresses(context, store),
              child: const Text('Saved addresses'),
            ),
            TextButton(
              onPressed: () =>
                  openScreen(context, NotificationsScreen(store: store)),
              child: const Text('Open notifications'),
            ),
            const Text(
              'Settings are saved on this device and kept after restart.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: AndazColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}
