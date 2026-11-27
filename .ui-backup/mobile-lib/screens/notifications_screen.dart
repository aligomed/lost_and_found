import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';
import 'claims_screen.dart';
import 'report_detail_screen.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _icon(String type) => switch (type) {
        'match' => Icons.auto_awesome,
        'message' => Icons.chat_bubble_outline,
        'claim_new' || 'claim_decision' => Icons.verified_user_outlined,
        'report_approved' => Icons.check_circle_outline,
        'report_rejected' => Icons.block,
        _ => Icons.notifications_outlined,
      };

  void _open(BuildContext context, AppNotification n) {
    final d = n.data;
    Widget? page;
    if (d['conversation_id'] != null) {
      page = ChatScreen(conversationId: d['conversation_id'], title: n.title);
    } else if (n.type.startsWith('claim')) {
      page = const ClaimsScreen();
    } else if (d['report_id'] != null) {
      page = ReportDetailScreen(reportId: d['report_id']);
    }
    if (page != null) Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Notifications')), actions: [
        TextButton(
          onPressed: () async {
            await ref.read(apiProvider).markAllRead();
            ref.invalidate(notificationsProvider);
            ref.invalidate(meProvider);
          },
          child: Text(context.tr('Mark all read')),
        ),
      ]),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(notificationsProvider.future),
        child: AsyncView(
          value: list,
          onRetry: () => ref.invalidate(notificationsProvider),
          data: (items) => items.isEmpty
              ? ListView(children: [EmptyState(icon: Icons.notifications_none, text: context.tr('No notifications yet.'))])
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final n = items[i];
                    return ListTile(
                      leading: Icon(_icon(n.type)),
                      title: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.normal : FontWeight.bold)),
                      subtitle: Text('${n.body}\n${context.fmtDate(n.createdAt.toLocal(), 'd MMM, HH:mm')}'),
                      isThreeLine: true,
                      onTap: () => _open(context, n),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
