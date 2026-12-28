import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pickup_point.dart';
import '../theme.dart';

/// The assignment's key-free Flutter alternative: OpenStreetMap tiles.
class PickupMap extends StatefulWidget {
  const PickupMap({
    super.key,
    required this.points,
    required this.onMarkerTap,
    this.userLocation,
    this.locationRequest = 0,
    this.nearestLocation,
  });

  final List<PickupPoint> points;
  final ValueChanged<PickupPoint> onMarkerTap;
  final LatLng? userLocation;
  final int locationRequest;
  final LatLng? nearestLocation;

  @override
  State<PickupMap> createState() => _PickupMapState();
}

class _PickupMapState extends State<PickupMap> {
  static const _faisalabad = LatLng(31.4187, 73.0791);
  final _controller = MapController();
  bool _ready = false;

  LatLng _coordinate(PickupPoint point) => LatLng(point.lat, point.lng);

  void _fit(List<LatLng> coordinates) {
    if (!_ready || !mounted) return;
    if (coordinates.isEmpty) {
      _controller.move(_faisalabad, 13);
    } else if (coordinates.length == 1 ||
        coordinates.every((point) => point == coordinates.first)) {
      _controller.move(coordinates.first, 15);
    } else {
      _controller.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(coordinates),
        padding: const EdgeInsets.all(48),
        maxZoom: 15,
      ));
    }
  }

  void _fitPoints() => _fit(widget.points.map(_coordinate).toList());

  void _focusLocation() {
    if (!_ready || !mounted) return;
    final user = widget.userLocation;
    if (user == null) {
      _fitPoints();
    } else if (widget.nearestLocation != null) {
      _fit([user, widget.nearestLocation!]);
    } else {
      _controller.move(user, 14);
    }
  }

  @override
  void didUpdateWidget(covariant PickupMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locationRequest != widget.locationRequest ||
        oldWidget.points != widget.points ||
        oldWidget.nearestLocation != widget.nearestLocation) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusLocation());
    }
  }

  void _zoom(double amount) {
    if (!_ready) return;
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + amount).clamp(2, 19).toDouble());
  }

  Future<void> _attribution() async {
    try {
      await launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      // Credit stays visible even if an external browser cannot open.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 260,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: _faisalabad,
                initialZoom: 13,
                minZoom: 2,
                maxZoom: 19,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onMapReady: () {
                  _ready = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) => _focusLocation());
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.shopease.assignment4',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    for (final point in widget.points)
                      Marker(
                        point: _coordinate(point),
                        width: 48,
                        height: 48,
                        child: IconButton(
                          tooltip: point.name,
                          onPressed: () => widget.onMarkerTap(point),
                          icon: const Icon(Icons.location_on_rounded,
                            size: 38, color: AppColors.orange,
                            shadows: [Shadow(blurRadius: 3, color: Colors.black54)]),
                        ),
                      ),
                  ],
                ),
                if (widget.userLocation != null)
                  IgnorePointer(
                    child: MarkerLayer(
                      markers: [
                        Marker(
                          point: widget.userLocation!,
                          width: 32,
                          height: 32,
                          child: Semantics(
                            label: 'Your location',
                            child: Center(
                              child: Container(
                                width: 21,
                                height: 21,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF1976D2),
                                  border: Border.all(color: Colors.white, width: 3),
                                  boxShadow: const [
                                    BoxShadow(color: Colors.black38, blurRadius: 5),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: colors.surface,
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(tooltip: 'Zoom in', icon: const Icon(Icons.add),
                        onPressed: () => _zoom(1)),
                    IconButton(tooltip: 'Zoom out', icon: const Icon(Icons.remove),
                        onPressed: () => _zoom(-1)),
                    IconButton(tooltip: 'Show all pickup points',
                        icon: const Icon(Icons.center_focus_strong), onPressed: _fitPoints),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              child: Material(
                color: colors.surface,
                child: InkWell(
                  onTap: _attribution,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    child: Text('© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 11, color: colors.onSurface)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
