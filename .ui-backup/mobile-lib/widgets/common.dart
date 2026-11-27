import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n.dart';
import '../core/models.dart';
import '../core/theme.dart';

/// Small rounded label with an icon; colour carries meaning together with text and icon.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, required this.icon, this.filled = true});
  final String label;
  final Color color;
  final IconData icon;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsetsDirectional.fromSTEB(6, 3, 9, 3),
        decoration: BoxDecoration(
          color: filled ? color.withValues(alpha: 0.10) : null,
          border: filled ? null : Border.all(color: color.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12, height: 1.3)),
        ]),
      );
}

class TypeChip extends StatelessWidget {
  const TypeChip(this.type, {super.key});
  final String type;
  @override
  Widget build(BuildContext context) {
    final lost = type == 'lost';
    return _Pill(
      label: context.tr(lost ? 'Lost' : 'Found'),
      color: typeColor(context, lost),
      icon: lost ? Icons.search_off_rounded : Icons.inventory_2_outlined,
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) =>
      _Pill(label: context.tr(statusLabels[status] ?? status), color: statusColor(status, dark: Theme.of(context).brightness == Brightness.dark), icon: statusIcon(status), filled: false);
}

class Thumb extends StatelessWidget {
  const Thumb(this.url, {super.key, this.size = 84});
  final String? url;
  final double size;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      color: scheme.surfaceContainer,
      child: Icon(Icons.image_outlined, color: scheme.outline, size: size * 0.36),
    );
    final radius = BorderRadius.circular(12);
    if (url == null) return ClipRRect(borderRadius: radius, child: placeholder);
    return ClipRRect(
      borderRadius: radius,
      child: CachedNetworkImage(
        imageUrl: url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Signed URLs change on every request; cache by the storage path instead.
        cacheKey: Uri.parse(url!).path,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      ),
    );
  }
}

class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, this.onTap, this.trailing});
  final Report report;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Thumb(r.photoUrls.isEmpty ? null : r.photoUrls.first),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      TypeChip(r.type),
                      if (r.isMine) StatusChip(r.status),
                    ]),
                    const SizedBox(height: 6),
                    Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                    const SizedBox(height: 2),
                    Row(children: [
                      Icon(Icons.place_outlined, size: 14, color: muted),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          [if (r.city != null) context.city(r.city), context.fmtDate(r.eventDate)].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall,
                        ),
                      ),
                    ]),
                    if (r.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(r.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.bodySmall),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Section heading with optional supporting line.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ]),
      );
}

/// Renders an AsyncValue with consistent loading / error states.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.onRetry});
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: data,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _Message(
        icon: Icons.cloud_off_outlined,
        text: '$e',
        action: onRetry == null
            ? null
            : OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(context.tr('Retry'))),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => _Message(icon: icon, text: text);
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: scheme.primary),
          ),
          const SizedBox(height: 16),
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      ),
    );
  }
}

/// Switches between Arabic and English.
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
        icon: const Icon(Icons.translate, size: 20),
        label: Text(context.isArabic ? 'English' : 'العربية'),
        onPressed: () => ref.read(localeProvider.notifier).toggle(),
      );
}

void showError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      const Icon(Icons.error_outline, color: Colors.white),
      const SizedBox(width: 10),
      Expanded(child: Text('$e')),
    ]),
    backgroundColor: const Color(0xFFB91C1C),
  ));
}

void showInfo(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      const Icon(Icons.check_circle_outline, color: Colors.white),
      const SizedBox(width: 10),
      Expanded(child: Text(msg)),
    ]),
  ));
}
