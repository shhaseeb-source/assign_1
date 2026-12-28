import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/pickup_point.dart';
import '../services/pickup_service.dart';
import '../services/pickup_location_service.dart';
import '../services/pickup_distance_service.dart';
import '../services/pickup_directions_service.dart';
import '../services/shop_service.dart';
import '../shop_widgets.dart';
import '../widgets.dart';
import '../widgets/pickup_map.dart';

class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key, this.selectedPointId});

  final String? selectedPointId;

  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  final _service = PickupService();
  late Future<List<PickupPoint>> _loading;
  String _query = '';
  final _location = PickupLocationService();
  final _directions = PickupDirectionsService();
  Position? _position;
  int _locationRequest = 0;
  bool _finding = false;
  String? _locationError;
  LocationRecovery _recovery = LocationRecovery.none;

  Future<void> _findNearest() async {
    if (_finding) return;
    setState(() {
      _finding = true;
      _locationError = null;
      _recovery = LocationRecovery.none;
      _position = null;
    });
    try {
      final position = await _location.locate();
      if (!mounted) return;
      setState(() {
        _position = position;
        _locationRequest++;
      });
    } on PickupLocationException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationError = error.message;
        _recovery = error.recovery;
      });
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _openSettings() async {
    final opened = await _location.openSettings(_recovery);
    if (!opened && mounted) {
      showMessage(context, 'Open your phone settings to enable location.');
    }
  }

  @override
  void initState() {
    super.initState();
    _loading = _service.loadPoints();
  }

  void _reload() => setState(() {
    _query = '';
    _loading = _service.loadPoints();
  });

  Future<void> _openDirections(PickupPoint point) async {
    final opened = await _directions.open(point);
    if (mounted && !opened) {
      showMessage(context, 'No map app or browser could open directions.');
    }
  }

  bool _picked = false;

  void _pick(PickupPoint point) {
    if (_picked || !mounted) return;
    _picked = true;
    Navigator.of(context).pop(point);
  }

  Future<void> _showMarker(PickupPoint point) async {
    final selected = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_outlined),
                title: Text(point.name),
                subtitle: Text(point.address),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => Navigator.of(sheetContext).pop(true),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Choose this pickup point'),
              ),
              OutlinedButton.icon(
                onPressed: () => _openDirections(point),
                icon: const Icon(Icons.directions_outlined),
                label: const Text('Directions'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == true && mounted) _pick(point);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pickup points'),
        actions: [
          IconButton(
            tooltip: 'Refresh pickup points',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<PickupPoint>>(
          future: _loading,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ShopStatus(
                message: 'Could not load pickup points.\n${ShopService.message(snapshot.error!)}',
                onRetry: _reload,
                icon: Icons.cloud_off_outlined,
              );
            }
            final points = snapshot.data!;
            final position = _position;
            final ranked = position == null
                ? <PickupDistance>[]
                : rankPickupPoints(
                    points,
                    latitude: position.latitude,
                    longitude: position.longitude,
                  );
            final distances = {for (final distance in ranked) distance.point.id: distance};
            final nearest = ranked.isEmpty ? null : ranked.first;
            final ordered = position == null
                ? points
                : ranked.map((distance) => distance.point).toList();
            final visible = ordered.where((point) {
              final query = _query.trim().toLowerCase();
              return point.name.toLowerCase().contains(query) ||
                  point.address.toLowerCase().contains(query);
            }).toList();
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Collect your order for free',
                          style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text('${points.length} pickup points available',
                          style: TextStyle(color: colors.onSurfaceVariant)),
                        const SizedBox(height: 12),
                        PickupMap(
                          points: points,
                          onMarkerTap: _showMarker,
                          userLocation: _position == null ? null :
                            LatLng(_position!.latitude, _position!.longitude),
                          locationRequest: _locationRequest,
                          nearestLocation: nearest == null ? null :
                            LatLng(nearest.point.lat, nearest.point.lng),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: _finding ? null : _findNearest,
                          icon: _finding
                              ? const SizedBox(
                                  width: 18, height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location_rounded),
                          label: Text(_finding ? 'Finding your location...' :
                            'Find nearest pickup point'),
                        ),
                        if (_locationError != null) ...[
                          const SizedBox(height: 8),
                          Text(_locationError!, style: TextStyle(color: colors.error)),
                          if (_recovery != LocationRecovery.none)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: _openSettings,
                                child: const Text('Open settings'),
                              ),
                            ),
                        ],
                        if (_position != null) ...[
                          const SizedBox(height: 8),
                          if (nearest != null)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.secondaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                leading: Icon(Icons.near_me_rounded, color: colors.onSecondaryContainer),
                                title: Text('Nearest: ${nearest.point.name}',
                                  style: TextStyle(fontWeight: FontWeight.w800,
                                    color: colors.onSecondaryContainer)),
                                subtitle: Text('${nearest.label} · Straight-line distance',
                                  style: TextStyle(color: colors.onSecondaryContainer)),
                              ),
                            ),
                          Text('You are here (±${_position!.accuracy.round()} m)',
                            style: TextStyle(color: colors.onSurfaceVariant)),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search by name or address',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          textInputAction: TextInputAction.search,
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ],
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: ShopStatus(
                      message: points.isEmpty
                          ? 'No pickup points available yet.'
                          : 'No pickup points match your search.',
                      icon: Icons.store_mall_directory_outlined,
                      onRetry: points.isEmpty ? _reload : null,
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  sliver: SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final point = visible[index];
                      final distance = distances[point.id];
                      final isNearest = nearest?.point.id == point.id;
                      return Card(
                        color: isNearest ? colors.secondaryContainer : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isNearest ? colors.secondary : colors.outlineVariant,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _pick(point),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: colors.secondaryContainer,
                                      foregroundColor: colors.onSecondaryContainer,
                                      child: const Icon(Icons.storefront_outlined),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(point.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                          const SizedBox(height: 4),
                                          Text(point.address),
                                          if (widget.selectedPointId == point.id)
                                            const Text('Currently selected',
                                              style: TextStyle(fontWeight: FontWeight.w700)),
                                          if (isNearest)
                                            Text('Nearest point', style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: colors.onSecondaryContainer,
                                            )),
                                        ],
                                      ),
                                    ),
                                    if (distance != null) ...[
                                      const SizedBox(width: 8),
                                      Text(distance.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _openDirections(point),
                                      icon: const Icon(Icons.directions_outlined),
                                      label: const Text('Directions'),
                                    ),
                                    FilledButton.tonalIcon(
                                      onPressed: () => _pick(point),
                                      icon: const Icon(Icons.check_rounded),
                                      label: const Text('Choose'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
