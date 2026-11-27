import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

/// Ownership claims: incoming (on items I found) and outgoing (items I claimed).
class ClaimsScreen extends ConsumerWidget {
  const ClaimsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Ownership claims')),
          bottom: TabBar(tabs: [Tab(text: context.tr('On items I found')), Tab(text: context.tr('My claims'))]),
        ),
        body: TabBarView(children: [
          _ClaimList(provider: incomingClaimsProvider, incoming: true),
          _ClaimList(provider: myClaimsProvider, incoming: false),
        ]),
      ),
    );
  }
}

class _ClaimList extends ConsumerWidget {
  const _ClaimList({required this.provider, required this.incoming});
  final FutureProvider<List<Claim>> provider;
  final bool incoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.refresh(provider.future),
      child: AsyncView(
        value: ref.watch(provider),
        onRetry: () => ref.invalidate(provider),
        data: (claims) => claims.isEmpty
            ? ListView(children: [
                EmptyState(
                  icon: Icons.verified_user_outlined,
                  text: context.tr(incoming ? 'Nobody has claimed your found items yet.' : 'You have not claimed any item.'),
                ),
              ])
            : ListView(
                padding: const EdgeInsets.all(12),
                children: claims.map((c) => _ClaimCard(claim: c, incoming: incoming, onChanged: () => ref.invalidate(provider))).toList(),
              ),
      ),
    );
  }
}

class _ClaimCard extends ConsumerWidget {
  const _ClaimCard({required this.claim, required this.incoming, required this.onChanged});
  final Claim claim;
  final bool incoming;
  final VoidCallback onChanged;

  Future<void> _run(BuildContext context, Future<void> Function() fn) async {
    try {
      await fn();
      onChanged();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.read(apiProvider);
    final c = claim;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(c.foundReport?.title ?? context.tr('Item'), style: Theme.of(context).textTheme.titleMedium)),
            StatusChip(c.status),
          ]),
          const SizedBox(height: 6),
          if (incoming) Text(context.tr('Claimed by {name}', {'name': c.claimantName})),
          const SizedBox(height: 6),
          Text(context.tr('Answer: {answer}', {'answer': c.answer})),
          if (incoming && c.verificationSecret != null) ...[
            const SizedBox(height: 4),
            Text(context.tr('Your verification detail: {secret}', {'secret': c.verificationSecret}), style: TextStyle(color: Theme.of(context).colorScheme.tertiary)),
          ],
          if (c.decisionNote != null) Text(context.tr('Note: {note}', {'note': c.decisionNote}), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            if (incoming && c.status == 'pending') ...[
              FilledButton(
                onPressed: () => _run(context, () async {
                  final convId = await api.decideClaim(c.id, true);
                  if (convId != null && context.mounted) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: convId, title: c.foundReport?.title ?? context.tr('Chat'))));
                  }
                }),
                child: Text(context.tr('Answer matches — accept')),
              ),
              OutlinedButton(
                onPressed: () => _run(context, () async {
                  await api.decideClaim(c.id, false, note: context.tr('The answer did not match the item'));
                }),
                child: Text(context.tr('Reject')),
              ),
            ],
            if (c.status == 'approved')
              FilledButton.tonal(
                onPressed: () => _run(context, () => api.markReturned(c.id)),
                child: Text(context.tr('Mark as returned')),
              ),
            if (!incoming && c.status == 'pending')
              TextButton(onPressed: () => _run(context, () => api.cancelClaim(c.id)), child: Text(context.tr('Cancel claim'))),
          ]),
        ]),
      ),
    );
  }
}
