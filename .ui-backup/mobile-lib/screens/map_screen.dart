import 'dart:async';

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
import 'report_detail_screen.dart';

/// Reports on an OpenStreetMap map. Loads the reports inside the visible area.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _map = MapController();
  List<Report> _reports = [];
  Report? _selected;
  Timer? _debounce;
  bool _loading = false;

  Future<void> _load() async {
    final b = _map.camera.visibleBounds;
    setState(() => _loading = true);
    try {
      final items = await ref.read(apiProvider).reports(bbox: '${b.south},${b.west},${b.north},${b.east}', limit: 200);
      if (mounted) setState(() => _reports = items.where((r) => r.hasLocation).toList());
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onMove() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _load);
  }

  Future<void> _locate() async {
    final p = await currentPosition();
    if (p != null) _map.move(p, 14);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Map')), actions: [
        if (_loading) const Padding(padding: EdgeInsets.all(16), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
        IconButton(onPressed: _locate, icon: const Icon(Icons.my_location), tooltip: context.tr('My location')),
      ]),
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: libyaCenter,
            initialZoom: 11,
            onMapReady: _load,
            onPositionChanged: (_, hasGesture) {
              if (hasGesture) _onMove();
            },
            onTap: (_, _) => setState(() => _selected = null),
          ),
          children: [
            osmTiles(),
            MarkerLayer(
              markers: _reports
                  .map((r) => Marker(
                        point: LatLng(r.lat!, r.lng!),
                        width: 36,
                        height: 36,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          onTap: () => setState(() => _selected = r),
                          child: Icon(Icons.location_on, size: 36, color: r.isLost ? AppColors.lost : AppColors.found),
                        ),
                      ))
                  .toList(),
            ),
            const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
          ],
        ),
        PositionedDirectional(
          start: 12,
          top: 12,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(children: [
                const Icon(Icons.circle, size: 12, color: AppColors.lost),
                const SizedBox(width: 4),
                Text(context.tr('Lost')),
                const SizedBox(width: 12),
                const Icon(Icons.circle, size: 12, color: AppColors.found),
                const SizedBox(width: 4),
                Text(context.tr('Found')),
              ]),
            ),
          ),
        ),
        if (_selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: ReportCard(
              report: _selected!,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportDetailScreen(reportId: _selected!.id))),
            ),
          ),
      ]),
    );
  }
}
