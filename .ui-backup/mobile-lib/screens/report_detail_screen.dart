import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../core/i18n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/location_picker.dart';
import 'chat_screen.dart';

class ReportDetailScreen extends ConsumerWidget {
  const ReportDetailScreen({super.key, required this.reportId});
  final String reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(reportProvider(reportId));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Report')),
        actions: [
          if (report.value != null && !report.value!.isMine)
            PopupMenuButton<String>(
              onSelected: (v) => _flag(context, ref),
              itemBuilder: (_) => [PopupMenuItem(value: 'flag', child: Text(context.tr('Report as suspicious')))],
            ),
        ],
      ),
      body: AsyncView(
        value: report,
        onRetry: () => ref.invalidate(reportProvider(reportId)),
        data: (r) => RefreshIndicator(
          onRefresh: () => ref.refresh(reportProvider(reportId).future),
          child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            if (r.photoUrls.isNotEmpty)
              SizedBox(
                height: 260,
                child: PageView(
                  children: r.photoUrls
                      .map((u) => CachedNetworkImage(imageUrl: u, cacheKey: Uri.parse(u).path, fit: BoxFit.cover))
                      .toList(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [TypeChip(r.type), const SizedBox(width: 8), StatusChip(r.status)]),
                const SizedBox(height: 8),
                Text(r.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  '${context.tr(r.isLost ? 'Lost on {date}' : 'Found on {date}', {'date': context.fmtDate(r.eventDate)})}'
                  '${r.city != null ? ' · ${context.city(r.city)}' : ''}${r.addressText != null ? ' · ${r.addressText}' : ''}',
                ),
                Text(context.tr('Posted by {name}', {'name': r.isMine ? context.tr('you') : r.ownerName}), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                if (r.description.isNotEmpty) Text(r.description),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  Chip(label: Text(ref.watch(categoriesProvider).value?.where((c) => c.slug == r.category).map(context.category).firstOrNull ?? r.category)),
                  if (r.color != null) Chip(label: Text(context.tr('Colour: {color}', {'color': r.color}))),
                  if (r.brand != null) Chip(label: Text(context.tr('Brand: {brand}', {'brand': r.brand}))),
                ]),
                if (r.ai != null) _AiCard(ai: r.ai!),
                if (r.isMine) ..._ownerSection(context, ref, r) else ..._visitorSection(context, ref, r),
              ]),
            ),
            if (r.hasLocation)
              SizedBox(
                height: 200,
                child: FlutterMap(
                  options: MapOptions(initialCenter: LatLng(r.lat!, r.lng!), initialZoom: 15),
                  children: [
                    osmTiles(),
                    MarkerLayer(markers: [
                      Marker(
                        point: LatLng(r.lat!, r.lng!),
                        width: 36,
                        height: 36,
                        alignment: Alignment.topCenter,
                        child: Icon(Icons.location_on, size: 36, color: r.isLost ? AppColors.lost : AppColors.found),
                      ),
                    ]),
                  ],
                ),
              ),
          ]),
        ),
      ),
    );
  }

  List<Widget> _ownerSection(BuildContext context, WidgetRef ref, Report r) {
    final matches = ref.watch(matchesProvider(r.id));
    return [
      if (r.status == 'pending')
        _Notice(icon: Icons.hourglass_top, text: context.tr('Waiting for review by an administrator. Matching starts once it is published.')),
      if (r.status == 'rejected') _Notice(icon: Icons.block, text: context.tr('Not approved: {reason}', {'reason': r.rejectionReason ?? context.tr('no reason given')})),
      if (r.secret != null) _Notice(icon: Icons.lock_outline, text: context.tr('Your private verification detail: {secret}', {'secret': r.secret})),
      const SizedBox(height: 16),
      Text(context.tr('Possible matches'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Text(context.tr('Suggested by AI. Review each one yourself — you decide whether it is your item.'), style: const TextStyle(fontSize: 12)),
      const SizedBox(height: 8),
      matches.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => Text('$e'),
        data: (list) => list.isEmpty
            ? Text(context.tr('No matches yet. We will notify you as soon as one is found.'))
            : Column(children: list.map((m) => _MatchTile(match: m, myReport: r)).toList()),
      ),
      const SizedBox(height: 16),
      Wrap(spacing: 8, children: [
        if (!['closed', 'returned'].contains(r.status))
          OutlinedButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            label: Text(context.tr('Close report')),
            onPressed: () async {
              await ref.read(apiProvider).closeReport(r.id);
              ref.invalidate(reportProvider(r.id));
              ref.invalidate(myReportsProvider);
            },
          ),
        TextButton.icon(
          icon: const Icon(Icons.delete_outline),
          label: Text(context.tr('Delete')),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(context.tr('Delete report?')),
                content: Text(context.tr('This removes the report and its photos permanently.')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Cancel'))),
                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('Delete'))),
                ],
              ),
            );
            if (ok != true) return;
            try {
              await ref.read(apiProvider).deleteReport(r.id);
              ref.invalidate(myReportsProvider);
              if (context.mounted) Navigator.pop(context);
            } catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
        ),
      ]),
    ];
  }

  List<Widget> _visitorSection(BuildContext context, WidgetRef ref, Report r) {
    if (['returned', 'closed'].contains(r.status)) {
      return [_Notice(icon: Icons.verified, text: context.tr('This item has already been returned or the report was closed.'))];
    }
    return [
      const SizedBox(height: 16),
      if (!r.isLost)
        FilledButton.icon(
          icon: const Icon(Icons.how_to_reg),
          label: Text(context.tr('This is mine — verify ownership')),
          onPressed: () => _claim(context, ref, r),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        icon: const Icon(Icons.chat_outlined),
        label: Text(context.tr(r.isLost ? 'I found this — contact the owner' : 'Message the finder')),
        onPressed: () async {
          try {
            final id = await ref.read(apiProvider).openConversation(r.id);
            if (context.mounted) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id, title: r.title)));
            }
          } catch (e) {
            if (context.mounted) showError(context, e);
          }
        },
      ),
      const SizedBox(height: 8),
      Text(
        context.tr('Phone numbers are never shared. Meet in a public place for the handover.'),
        style: const TextStyle(fontSize: 12),
      ),
    ];
  }

  Future<void> _claim(BuildContext context, WidgetRef ref, Report r) async {
    final ctrl = TextEditingController();
    final answer = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Verify ownership')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(context.tr(
              'Describe a detail only the owner would know (contents, marks, lock-screen picture…). The finder will compare it with what they recorded.')),
          const SizedBox(height: 12),
          TextField(controller: ctrl, maxLines: 3, decoration: InputDecoration(hintText: context.tr('Your answer'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: Text(context.tr('Send claim'))),
        ],
      ),
    );
    if (answer == null || answer.length < 3) return;
    try {
      await ref.read(apiProvider).createClaim(r.id, answer);
      ref.invalidate(myClaimsProvider);
      if (context.mounted) showInfo(context, context.tr('Claim sent. You will be notified when the finder responds.'));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _flag(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Report this post')),
        content: TextField(controller: ctrl, maxLines: 3, decoration: InputDecoration(hintText: context.tr('Why is it suspicious, fake or abusive?'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: Text(context.tr('Send'))),
        ],
      ),
    );
    if (reason == null || reason.length < 3) return;
    try {
      await ref.read(apiProvider).flagReport(reportId, reason);
      if (context.mounted) showInfo(context, context.tr('Thank you. An administrator will review it.'));
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

class _AiCard extends StatelessWidget {
  const _AiCard({required this.ai});
  final AiAttributes ai;
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 8),
        color: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.5),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.auto_awesome, size: 16), const SizedBox(width: 6), Text(context.tr('AI summary'), style: const TextStyle(fontWeight: FontWeight.bold))]),
            const SizedBox(height: 4),
            Text(context.isArabic && ai.summaryAr.isNotEmpty ? ai.summaryAr : ai.summaryEn),
          ]),
        ),
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: scheme.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ]),
    );
  }
}

class _MatchTile extends ConsumerWidget {
  const _MatchTile({required this.match, required this.myReport});
  final MatchItem match;
  final Report myReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = match;
    final pct = m.score.round();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ReportCard(
            report: m.other,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportDetailScreen(reportId: m.other.id))),
            trailing: Column(children: [
              Text('$pct%', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: pct >= 80 ? Colors.green.shade700 : Colors.orange.shade800)),
              Text(context.tr('match'), style: const TextStyle(fontSize: 11)),
            ]),
          ),
          const SizedBox(height: 6),
          Text(m.reasons, style: Theme.of(context).textTheme.bodySmall),
          Text(
            [if (m.distanceKm != null) context.tr('{km} km apart', {'km': m.distanceKm!.toStringAsFixed(1)}), if (m.dayGap != null) context.tr('{days} day(s) between reports', {'days': m.dayGap})].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (m.status == 'suggested')
              TextButton(
                onPressed: () async {
                  await ref.read(apiProvider).matchAction(m.id, 'dismiss');
                  ref.invalidate(matchesProvider(myReport.id));
                },
                child: Text(context.tr('Not mine')),
              ),
            FilledButton.tonal(
              onPressed: () async {
                try {
                  final id = await ref.read(apiProvider).openConversation(m.other.id, matchId: m.id);
                  if (context.mounted) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id, title: m.other.title)));
                  }
                } catch (e) {
                  if (context.mounted) showError(context, e);
                }
              },
              child: Text(context.tr('Contact')),
            ),
          ]),
        ]),
      ),
    );
  }
}
