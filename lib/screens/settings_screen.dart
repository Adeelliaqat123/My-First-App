import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_store.dart';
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
    listenable: store,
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
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Light', label: Text('Light')),
                      ButtonSegment(
                        value: 'Dark',
                        label: Text('Dark'),
                        enabled: false,
                      ),
                      ButtonSegment(
                        value: 'System',
                        label: Text('System'),
                        enabled: false,
                      ),
                    ],
                    selected: const {'Light'},
                    onSelectionChanged: (_) {},
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'The existing ANDAZ light theme is preserved.',
                    style: TextStyle(fontSize: 10, color: AndazColors.muted),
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
                      'English is the available language in this session.',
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
