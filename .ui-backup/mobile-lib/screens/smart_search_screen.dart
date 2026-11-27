import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/i18n.dart';
import '../core/models.dart';
import '../core/photos.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'auth_screens.dart' show libyanCities;
import 'report_detail_screen.dart';

/// AI-assisted smart search: describe the lost item (text and/or photo), get the
/// closest found reports, and answer short clarifying questions to narrow them down.
/// The user decides whether to contact a finder.
class SmartSearchScreen extends ConsumerStatefulWidget {
  const SmartSearchScreen({super.key});
  @override
  ConsumerState<SmartSearchScreen> createState() => _SmartSearchScreenState();
}

class _SmartSearchScreenState extends ConsumerState<SmartSearchScreen> {
  final _text = TextEditingController();
  Uint8List? _photo;
  String? _photoPath; // uploaded once, reused across refinements
  String? _category;
  String? _city;
  final List<Map<String, String>> _answers = [];

  bool _busy = false;
  bool _searched = false;
  bool _ai = true;
  List<SmartResult> _results = [];
  List<SmartQuestion> _questions = [];

  Future<void> _search() async {
    if (_text.text.trim().length < 3 && _photo == null) {
      showError(context, context.tr('Describe the item or add a photo'));
      return;
    }
    setState(() => _busy = true);
    final api = ref.read(apiProvider);
    try {
      if (_photo != null && _photoPath == null) _photoPath = await api.uploadPhoto(_photo!, folder: 'search');
      final res = await api.smartSearch({
        'text': _text.text.trim(),
        'photo': _photoPath,
        'category': _category,
        'city': _city,
        'answers': _answers,
      });
      setState(() {
        _results = res.results;
        _questions = res.questions;
        _ai = res.ai;
        _searched = true;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _answer(String question, String answer) {
    _answers.add({'question': question, 'answer': answer});
    _search();
  }

  void _reset() => setState(() {
        _answers.clear();
        _results = [];
        _questions = [];
        _searched = false;
      });

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Smart search')), actions: [
        if (_searched) TextButton(onPressed: _reset, child: Text(context.tr('New search'))),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _text,
          enabled: !_searched,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: context.tr('Describe what you lost'),
            hintText: context.tr('e.g. Black Samsung phone with a green case, lost near the university'),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        if (!_searched) ...[
          Row(children: [
            if (_photo != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(_photo!, width: 56, height: 56, fit: BoxFit.cover)),
              ),
            OutlinedButton.icon(
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(context.tr(_photo == null ? 'Add a photo (optional)' : 'Change photo')),
              onPressed: () async {
                final b = await PhotoHelper.pick(ImageSource.gallery);
                if (b != null) {
                  setState(() {
                    _photo = b;
                    _photoPath = null;
                  });
                }
              },
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('Category')),
                items: [
                  DropdownMenuItem(value: null, child: Text(context.tr('Any'))),
                  ...cats.map((c) => DropdownMenuItem(value: c.slug, child: Text(context.category(c)))),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _city,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('City')),
                items: [
                  DropdownMenuItem(value: null, child: Text(context.tr('Any'))),
                  ...libyanCities.map((c) => DropdownMenuItem(value: c, child: Text(context.city(c)))),
                ],
                onChanged: (v) => setState(() => _city = v),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _search,
            icon: const Icon(Icons.auto_awesome),
            label: Text(context.tr('Find similar found items')),
          ),
        ],
        if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (_searched && !_busy) ...[
          if (_answers.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _answers.map((a) => Chip(label: Text(a['answer']!), avatar: const Icon(Icons.check, size: 16))).toList(),
            ),
          for (final q in _questions) _QuestionCard(question: q, onAnswer: (a) => _answer(q.question, a)),
          const SizedBox(height: 8),
          if (!_ai)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(context.tr('AI is unavailable right now — showing keyword matches.'), style: const TextStyle(fontStyle: FontStyle.italic)),
            ),
          if (_results.isEmpty)
            EmptyState(icon: Icons.search_off, text: context.tr('No similar found items yet.\nPublish a lost report so we can notify you automatically.'))
          else ...[
            Text(context.tr('Closest found items'), style: Theme.of(context).textTheme.titleMedium),
            Text(context.tr('Suggestions only — open a report and decide yourself whether to contact the finder.'), style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            for (final r in _results)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ReportCard(
                    report: r.report,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportDetailScreen(reportId: r.report.id))),
                    trailing: Text('${r.score}%', style: Theme.of(context).textTheme.titleMedium),
                  ),
                  Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: Text(r.why, style: Theme.of(context).textTheme.bodySmall)),
                ]),
              ),
          ],
        ],
      ]),
    );
  }
}

class _QuestionCard extends StatefulWidget {
  const _QuestionCard({required this.question, required this.onAnswer});
  final SmartQuestion question;
  final ValueChanged<String> onAnswer;
  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  final _ctrl = TextEditingController();
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 12),
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.help_outline, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(widget.question.question, style: const TextStyle(fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...widget.question.options.map((o) => ActionChip(label: Text(o), onPressed: () => widget.onAnswer(o))),
                ActionChip(label: Text(context.tr("I don't know")), onPressed: () => widget.onAnswer(context.tr("I don't know"))),
              ],
            ),
            TextField(
              controller: _ctrl,
              decoration: InputDecoration(
                hintText: context.tr('Or type your answer'),
                isDense: true,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () {
                    if (_ctrl.text.trim().isNotEmpty) widget.onAnswer(_ctrl.text.trim());
                  },
                ),
              ),
            ),
          ]),
        ),
      );
}
