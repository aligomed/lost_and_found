import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(conversationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Messages'))),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(conversationsProvider.future),
        child: AsyncView(
          value: convs,
          onRetry: () => ref.invalidate(conversationsProvider),
          data: (items) => items.isEmpty
              ? ListView(children: [
                  EmptyState(icon: Icons.forum_outlined, text: context.tr('No conversations yet.\nContact a finder or owner from a report.')),
                ])
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = items[i];
                    return ListTile(
                      leading: CircleAvatar(child: Text(c.otherName.isEmpty ? '?' : c.otherName[0].toUpperCase())),
                      title: Text(c.otherName),
                      subtitle: Text('${c.reportTitle}\n${c.lastMessage ?? context.tr('No messages yet')}', maxLines: 2, overflow: TextOverflow.ellipsis),
                      isThreeLine: true,
                      trailing: Text(context.fmtDate(c.lastMessageAt.toLocal(), 'd MMM'), style: Theme.of(context).textTheme.bodySmall),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ChatScreen(conversationId: c.id, title: '${c.otherName} · ${c.reportTitle}')),
                        );
                        ref.invalidate(conversationsProvider);
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}
