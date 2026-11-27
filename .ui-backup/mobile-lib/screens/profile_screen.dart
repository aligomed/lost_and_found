import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/i18n.dart';
import '../core/providers.dart';
import '../core/push.dart';
import '../widgets/common.dart';
import 'auth_screens.dart' show libyanCities;
import 'claims_screen.dart';
import 'notifications_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, String? name, String? city) async {
    final nameCtrl = TextEditingController(text: name);
    String? selected = libyanCities.contains(city) ? city : null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(context.tr('Edit profile')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: context.tr('Display name'))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: selected,
              decoration: InputDecoration(labelText: context.tr('City')),
              items: libyanCities.map((c) => DropdownMenuItem(value: c, child: Text(context.city(c)))).toList(),
              onChanged: (v) => setState(() => selected = v),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('Save'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).updateMe(displayName: nameCtrl.text.trim(), city: selected);
      ref.invalidate(meProvider);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Profile'))),
      body: AsyncView(
        value: me,
        onRetry: () => ref.invalidate(meProvider),
        data: (m) => ListView(children: [
          const SizedBox(height: 16),
          CircleAvatar(radius: 36, child: Text((m.displayName ?? '?')[0].toUpperCase(), style: const TextStyle(fontSize: 28))),
          const SizedBox(height: 8),
          Text(m.displayName ?? '', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          Text('${context.city(m.city)}  ${m.phone == null ? '' : '\u2066${m.phone}\u2069'}', textAlign: TextAlign.center),
          if (m.isBlocked)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(context.tr('Your account is blocked. You can browse, but not publish or message.'), style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(context.tr('Edit profile')),
            onTap: () => _edit(context, ref, m.displayName, m.city),
          ),
          ListTile(
            leading: Badge(isLabelVisible: m.unread > 0, label: Text('${m.unread}'), child: const Icon(Icons.notifications_outlined)),
            title: Text(context.tr('Notifications')),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
              ref.invalidate(meProvider);
            },
          ),
          ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: Text(context.tr('Ownership claims')),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClaimsScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(context.tr('Language')),
            subtitle: Text(context.isArabic ? 'العربية' : 'English'),
            trailing: const LanguageButton(),
            onTap: () => ref.read(localeProvider.notifier).toggle(),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(context.tr('Privacy')),
            subtitle: Text(context.tr(
                'Your phone number is never shown to other users. Photos are analysed by an AI model to suggest matches; photos of identity documents are not sent to the AI. Final decisions are always made by people.')),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(context.tr('Sign out')),
            onTap: () async {
              await PushService.unregister(ref.read(apiProvider));
              await Supabase.instance.client.auth.signOut();
            },
          ),
        ]),
      ),
    );
  }
}
