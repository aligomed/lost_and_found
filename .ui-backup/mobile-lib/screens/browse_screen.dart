import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'auth_screens.dart' show libyanCities;
import 'notifications_screen.dart';
import 'report_detail_screen.dart';
import 'smart_search_screen.dart';

class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});
  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen> {
  final _search = TextEditingController();

  void _update(BrowseFilter f) => ref.read(browseFilterProvider.notifier).set(f);

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(browseFilterProvider);
    final reports = ref.watch(browseReportsProvider);
    final cats = ref.watch(categoriesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Lost & Found')),
        actions: [
          const LanguageButton(),
          IconButton(
            tooltip: context.tr('Notifications'),
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: SearchBar(
            controller: _search,
            hintText: context.tr('Search items…'),
            leading: const Icon(Icons.search),
            onSubmitted: (v) => _update(filter.copyWith(q: v.trim())),
            trailing: [
              if (_search.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _search.clear();
                    _update(filter.copyWith(q: ''));
                  },
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: Text(context.tr('Smart search')),
              subtitle: Text(context.tr('Describe what you lost or add a photo — AI suggests the closest found items')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SmartSearchScreen())),
            ),
          ),
        ),
        SizedBox(
          height: 64, // 48 px controls + 8 px padding above and below
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'all', label: Text(context.tr('All'))),
                ButtonSegment(value: 'lost', label: Text(context.tr('Lost'))),
                ButtonSegment(value: 'found', label: Text(context.tr('Found'))),
              ],
              selected: {filter.type ?? 'all'},
              showSelectedIcon: false,
              onSelectionChanged: (s) => _update(s.first == 'all' ? filter.copyWith(clearType: true) : filter.copyWith(type: s.first)),
            ),
            const SizedBox(width: 8),
            _Dropdown(
              label: (filter.city ?? '').isEmpty ? context.tr('Any city') : context.city(filter.city),
              items: {'': context.tr('Any city'), for (final c in libyanCities) c: context.city(c)},
              onSelected: (v) => _update(filter.copyWith(city: v)),
            ),
            const SizedBox(width: 8),
            _Dropdown(
              label: cats.where((c) => c.slug == filter.category).map(context.category).firstOrNull ?? context.tr('Any category'),
              items: {'': context.tr('Any category'), for (final c in cats) c.slug: context.category(c)},
              onSelected: (v) => _update(v.isEmpty ? filter.copyWith(clearCategory: true) : filter.copyWith(category: v)),
            ),
          ]),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(browseReportsProvider.future),
            child: AsyncView(
              value: reports,
              onRetry: () => ref.invalidate(browseReportsProvider),
              data: (items) => items.isEmpty
                  ? ListView(children: [EmptyState(icon: Icons.inbox_outlined, text: context.tr('No reports match your filters.'))])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => ReportCard(
                        report: items[i],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ReportDetailScreen(reportId: items[i].id)),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.label, required this.items, required this.onSelected});
  final String label;
  final Map<String, String> items; // value -> label
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        onSelected: onSelected,
        itemBuilder: (_) => items.entries.map((e) => PopupMenuItem(value: e.key, child: Text(e.value))).toList(),
        child: Chip(label: Text(label), avatar: const Icon(Icons.arrow_drop_down, size: 18)),
      );
}
