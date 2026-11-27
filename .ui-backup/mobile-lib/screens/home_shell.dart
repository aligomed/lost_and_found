import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/providers.dart';
import '../core/push.dart';
import '../main.dart';
import 'browse_screen.dart';
import 'conversations_screen.dart';
import 'map_screen.dart';
import 'my_reports_screen.dart';
import 'profile_screen.dart';
import 'report_form_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Register for push notifications once signed in.
    WidgetsBinding.instance.addPostFrameCallback((_) => PushService.register(ref.read(apiProvider), messengerKey));
  }

  Future<void> _newReport() async {
    final type = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.search_off),
            title: Text(context.tr('I lost something')),
            subtitle: Text(context.tr('Publish a lost item report')),
            onTap: () => Navigator.pop(ctx, 'lost'),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism),
            title: Text(context.tr('I found something')),
            subtitle: Text(context.tr('Help the owner get it back')),
            onTap: () => Navigator.pop(ctx, 'found'),
          ),
        ]),
      ),
    );
    if (type == null || !mounted) return;
    final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ReportFormScreen(type: type)));
    if (created == true) {
      ref.invalidate(myReportsProvider);
      setState(() => _index = 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(meProvider).value?.unread ?? 0;
    const pages = [BrowseScreen(), MapScreen(), MyReportsScreen(), ConversationsScreen(), ProfileScreen()];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: _index <= 2
          ? FloatingActionButton.extended(onPressed: _newReport, icon: const Icon(Icons.add), label: Text(context.tr('Report')))
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (i == 2) ref.invalidate(myReportsProvider);
          if (i == 3) ref.invalidate(conversationsProvider);
        },
        destinations: [
          NavigationDestination(icon: const Icon(Icons.search), label: context.tr('Browse')),
          NavigationDestination(icon: const Icon(Icons.map_outlined), label: context.tr('Map')),
          NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), label: context.tr('My reports')),
          NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), label: context.tr('Messages')),
          NavigationDestination(
            icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.person_outline)),
            label: context.tr('Profile'),
          ),
        ],
      ),
    );
  }
}
