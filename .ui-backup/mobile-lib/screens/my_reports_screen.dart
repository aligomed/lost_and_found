import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'claims_screen.dart';
import 'report_detail_screen.dart';

class MyReportsScreen extends ConsumerWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(myReportsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('My reports')), actions: [
        TextButton.icon(
          icon: const Icon(Icons.verified_user_outlined),
          label: Text(context.tr('Claims')),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClaimsScreen())),
        ),
      ]),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myReportsProvider.future),
        child: AsyncView(
          value: reports,
          onRetry: () => ref.invalidate(myReportsProvider),
          data: (items) => items.isEmpty
              ? ListView(children: [
                  EmptyState(icon: Icons.post_add, text: context.tr('You have no reports yet.\nTap “Report” to publish a lost or found item.')),
                ])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => ReportCard(
                    report: items[i],
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => ReportDetailScreen(reportId: items[i].id)));
                      ref.invalidate(myReportsProvider);
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
