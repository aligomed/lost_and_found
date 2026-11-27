import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../core/i18n.dart';
import '../core/photos.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/location_picker.dart';
import 'auth_screens.dart' show libyanCities;

class ReportFormScreen extends ConsumerStatefulWidget {
  const ReportFormScreen({super.key, required this.type});
  final String type; // lost | found
  @override
  ConsumerState<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends ConsumerState<ReportFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _color = TextEditingController();
  final _brand = TextEditingController();
  final _address = TextEditingController();
  final _secret = TextEditingController();
  final List<Uint8List> _photos = [];
  String? _category;
  String? _city;
  DateTime _date = DateTime.now();
  LatLng? _point;
  bool _busy = false;
  String _progress = '';

  bool get _isLost => widget.type == 'lost';

  @override
  void initState() {
    super.initState();
    _city = ref.read(meProvider).value?.city;
  }

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera), title: Text(context.tr('Camera')), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library), title: Text(context.tr('Gallery')), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return;
    final bytes = await PhotoHelper.pick(source);
    if (bytes != null) setState(() => _photos.add(bytes));
  }

  Future<void> _pickLocation() async {
    final p = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => LocationPickerScreen(initial: _point)));
    if (p != null) setState(() => _point = p);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_category == 'documents' && _photos.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.tr('Sensitive document')),
          content: Text(context.tr(
              'Photos of ID cards or passports can expose personal data. We recommend removing the photo and describing the document in words instead. Continue anyway?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('Edit'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('Continue'))),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy = true);
    final api = ref.read(apiProvider);
    try {
      final paths = <String>[];
      for (var i = 0; i < _photos.length; i++) {
        setState(() => _progress = context.tr('Uploading photo {i}/{n}…', {'i': i + 1, 'n': _photos.length}));
        paths.add(await api.uploadPhoto(_photos[i]));
      }
      setState(() => _progress = context.tr('Publishing…'));
      await api.createReport({
        'type': widget.type,
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        'category': _category,
        'color': _color.text.trim().isEmpty ? null : _color.text.trim(),
        'brand': _brand.text.trim().isEmpty ? null : _brand.text.trim(),
        'event_date': _date.toIso8601String().substring(0, 10),
        'lat': _point?.latitude,
        'lng': _point?.longitude,
        'city': _city,
        'address_text': _address.text.trim().isEmpty ? null : _address.text.trim(),
        'photos': paths,
        'secret': _secret.text.trim().isEmpty ? null : _secret.text.trim(),
      });
      if (!mounted) return;
      showInfo(context, context.tr('Report submitted. It will be published after review, and AI matching will start automatically.'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(_isLost ? 'Report a lost item' : 'Report a found item'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          // Photos
          SizedBox(
            height: 96,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (var i = 0; i < _photos.length; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Stack(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(_photos[i], width: 96, height: 96, fit: BoxFit.cover)),
                    PositionedDirectional(
                      end: 0,
                      top: 0,
                      child: IconButton.filledTonal(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() => _photos.removeAt(i)),
                      ),
                    ),
                  ]),
                ),
              if (_photos.length < 5)
                InkWell(
                  onTap: _addPhoto,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 96,
                    decoration: BoxDecoration(border: Border.all(color: Theme.of(context).colorScheme.outline), borderRadius: BorderRadius.circular(8)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_a_photo), Text(context.tr('Add photo'))]),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            decoration: InputDecoration(labelText: context.tr('Title *'), hintText: context.tr('e.g. Black leather wallet')),
            validator: (v) => (v == null || v.trim().length < 3) ? context.tr('At least 3 characters') : null,
            maxLength: 120,
          ),
          const SizedBox(height: 8),
          cats.when(
            data: (list) => DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: InputDecoration(labelText: context.tr('Category *')),
              items: list.map((c) => DropdownMenuItem(value: c.slug, child: Text(context.category(c)))).toList(),
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? context.tr('Choose a category') : null,
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(context.tr('Could not load categories: {error}', {'error': e})),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _desc,
            decoration: InputDecoration(labelText: context.tr('Description'), hintText: context.tr('Appearance, stickers, case, where exactly…'), alignLabelWithHint: true),
            maxLines: 4,
            maxLength: 2000,
          ),
          Row(children: [
            Expanded(child: TextFormField(controller: _color, decoration: InputDecoration(labelText: context.tr('Colour')))),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: _brand, decoration: InputDecoration(labelText: context.tr('Brand')))),
          ]),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(context.tr(_isLost ? 'Date lost' : 'Date found')),
            subtitle: Text(context.fmtDate(_date)),
            trailing: const Icon(Icons.edit_calendar),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now(),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          DropdownButtonFormField<String>(
            initialValue: libyanCities.contains(_city) ? _city : null,
            decoration: InputDecoration(labelText: context.tr('City *')),
            items: libyanCities.map((c) => DropdownMenuItem(value: c, child: Text(context.city(c)))).toList(),
            onChanged: (v) => setState(() => _city = v),
            validator: (v) => v == null ? context.tr('Choose a city') : null,
          ),
          const SizedBox(height: 16),
          TextFormField(controller: _address, decoration: InputDecoration(labelText: context.tr('Place'), hintText: context.tr('e.g. University cafeteria'))),
          const SizedBox(height: 12),
          Card(
            child: InkWell(
              onTap: _pickLocation,
              child: SizedBox(
                height: 140,
                child: _point == null
                    ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.add_location_alt), Text(context.tr('Set location on the map'))]))
                    : IgnorePointer(
                        child: FlutterMap(
                          key: ValueKey(_point),
                          options: MapOptions(initialCenter: _point!, initialZoom: 15),
                          children: [
                            osmTiles(),
                            MarkerLayer(markers: [
                              Marker(point: _point!, width: 32, height: 32, alignment: Alignment.topCenter, child: const Icon(Icons.location_on, color: Colors.red, size: 32)),
                            ]),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          if (!_isLost) ...[
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [const Icon(Icons.lock_outline), const SizedBox(width: 8), Expanded(child: Text(context.tr('Ownership verification (private)'), style: const TextStyle(fontWeight: FontWeight.bold)))]),
                  const SizedBox(height: 4),
                  Text(context.tr('Write a detail only the real owner would know (e.g. what is inside, the lock-screen picture). It is never shown publicly or sent to the AI.')),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _secret,
                    decoration: InputDecoration(labelText: context.tr('Confidential detail'), filled: true),
                    maxLines: 2,
                    validator: (v) => (v == null || v.trim().length < 3) ? context.tr('Required for found items') : null,
                  ),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _submit,
            icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send),
            label: Text(_busy ? _progress : context.tr('Publish report')),
          ),
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}
