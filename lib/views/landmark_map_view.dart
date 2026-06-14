import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../controllers/landmark_controller.dart';
import '../models/landmark.dart';
import '../theme/app_theme.dart';
import 'landmark_detail_page.dart';

class LandmarkMapView extends StatefulWidget {
  const LandmarkMapView({super.key});

  @override
  State<LandmarkMapView> createState() => _LandmarkMapViewState();
}

class _LandmarkMapViewState extends State<LandmarkMapView> {
  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _initialized = false;
  bool _showSearchAreaButton = false;
  bool _isLoadingRoute = false;
  LandmarkRouteResult? _route;

  bool get _isRouting => _route != null || _isLoadingRoute;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<LandmarkController>();
    final isEn = controller.isEnglish;
    final userLoc = controller.userLocation;
    final selected = controller.selectedLandmark;
    final landmarks = _isRouting && selected != null
        ? [selected]
        : controller.mapLandmarks;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: const LatLng(16.0, 106.0),
            initialZoom: 5.3,
            onMapReady: () {
              _mapReady = true;
              _initializeAtCurrentLocation(controller);
            },
            onPositionChanged: (_, hasGesture) {
              if (hasGesture && !_isRouting && !_showSearchAreaButton) {
                setState(() => _showSearchAreaButton = true);
              }
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.dia_danh_vietnam',
              maxZoom: 19,
            ),
            if (_route != null && _route!.points.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _route!.points
                        .map((point) => LatLng(point.latitude, point.longitude))
                        .toList(),
                    color: Theme.of(
                      context,
                    ).extension<AppThemeColors>()!.accent,
                    strokeWidth: 5,
                  ),
                ],
              ),
            MarkerLayer(
              markers: _markers(controller, isEn, userLoc, landmarks),
            ),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: _header(isEn, landmarks.length),
        ),
        Positioned(
          top: 72,
          right: 12,
          child: FloatingActionButton.small(
            heroTag: 'map_locate',
            tooltip: isEn ? 'My location' : 'Vị trí hiện tại',
            onPressed: controller.isLocating
                ? null
                : () => _locate(controller, reloadArea: true),
            child: controller.isLocating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ),
        if (_showSearchAreaButton && !_isRouting)
          Positioned(
            top: 76,
            left: 0,
            right: 0,
            child: Center(
              child: FilledButton.icon(
                onPressed: controller.isLoadingMapLandmarks
                    ? null
                    : () => _loadCurrentBounds(controller),
                icon: controller.isLoadingMapLandmarks
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: Text(
                  isEn ? 'Search this area' : 'Tìm trong khu vực này',
                ),
              ),
            ),
          ),
        if (selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: _placePanel(controller, selected, isEn, userLoc),
          ),
      ],
    );
  }

  Future<void> _initializeAtCurrentLocation(
    LandmarkController controller,
  ) async {
    if (_initialized || !_mapReady) return;
    _initialized = true;
    controller.clearSelectedLandmark();
    await _locate(controller, reloadArea: true);
  }

  Future<void> _locate(
    LandmarkController controller, {
    required bool reloadArea,
  }) async {
    final message = await controller.locateCurrentUser();
    if (!mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message), showCloseIcon: true));
      return;
    }

    final location = controller.userLocation;
    if (location == null) return;
    _mapController.move(LatLng(location.latitude, location.longitude), 13.5);
    setState(() {
      _showSearchAreaButton = false;
      _route = null;
      _isLoadingRoute = false;
    });
    if (reloadArea) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await _loadCurrentBounds(controller);
    }
  }

  Future<void> _loadCurrentBounds(LandmarkController controller) async {
    if (!_mapReady) return;
    final bounds = _mapController.camera.visibleBounds;
    await controller.loadMapLandmarksInBounds(
      minLat: bounds.south,
      maxLat: bounds.north,
      minLng: bounds.west,
      maxLng: bounds.east,
    );
    if (!mounted) return;
    setState(() => _showSearchAreaButton = false);
    if (controller.mapErrorMessage.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.mapErrorMessage),
          showCloseIcon: true,
        ),
      );
    }
  }

  List<Marker> _markers(
    LandmarkController controller,
    bool isEn,
    Coordinate? userLoc,
    List<Landmark> landmarks,
  ) {
    return [
      if (userLoc != null)
        Marker(
          point: LatLng(userLoc.latitude, userLoc.longitude),
          width: 44,
          height: 44,
          child: const Icon(
            Icons.my_location,
            color: Colors.cyan,
            size: 32,
            shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
          ),
        ),
      ...landmarks.map(
        (landmark) => Marker(
          point: LatLng(
            landmark.coordinate.latitude,
            landmark.coordinate.longitude,
          ),
          width: 46,
          height: 50,
          child: Tooltip(
            message: landmark.getName(isEn),
            child: GestureDetector(
              onTap: () {
                if (_isRouting) return;
                controller.selectLandmark(landmark);
              },
              child: Icon(
                Icons.location_on,
                color: controller.selectedLandmark?.id == landmark.id
                    ? Colors.amber
                    : _categoryColor(landmark.category),
                size: 42,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _placePanel(
    LandmarkController controller,
    Landmark landmark,
    bool isEn,
    Coordinate? userLoc,
  ) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;

    return Card(
      color: colors.surface.withOpacity(0.96),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LandmarkDetailPage(landmark: landmark),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          landmark.getName(isEn),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          landmark.getAddress(isEn),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onSurfaceMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: isEn ? 'Close' : 'Đóng',
                  onPressed: () {
                    setState(() {
                      _route = null;
                      _isLoadingRoute = false;
                    });
                    controller.clearSelectedLandmark();
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (_route != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      Icons.route,
                      isEn ? 'Distance' : 'Khoảng cách',
                      _route!.distanceText,
                    ),
                  ),
                  Expanded(
                    child: _metric(
                      Icons.schedule,
                      isEn ? 'Drive time' : 'Thời gian',
                      _route!.durationText,
                    ),
                  ),
                  Expanded(
                    child: _metric(
                      Icons.alt_route,
                      isEn ? 'Route' : 'Tuyến',
                      _route!.source,
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: userLoc == null || _isLoadingRoute
                    ? null
                    : () => _startRoute(controller, landmark),
                icon: _isLoadingRoute
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.directions),
                label: Text(
                  userLoc == null
                      ? (isEn ? 'Location required' : 'Cần vị trí hiện tại')
                      : (isEn ? 'Directions' : 'Chỉ đường'),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _startRoute(
    LandmarkController controller,
    Landmark landmark,
  ) async {
    setState(() => _isLoadingRoute = true);
    final route = await controller.fetchRouteToLandmark(landmark);
    if (!mounted) return;
    setState(() {
      _route = route;
      _isLoadingRoute = false;
      _showSearchAreaButton = false;
    });
    if (route == null || route.points.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy tuyến đường phù hợp.'),
          showCloseIcon: true,
        ),
      );
      return;
    }
    _fitPoints(
      route.points
          .map((point) => LatLng(point.latitude, point.longitude))
          .toList(),
    );
  }

  void _fitPoints(List<LatLng> points) {
    if (points.length == 1) {
      _mapController.move(points.first, 14);
      return;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(42, 120, 42, 190),
      ),
    );
  }

  Widget _header(bool isEn, int count) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface.withOpacity(0.94),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          Icon(Icons.map, color: colors.accent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isRouting
                  ? (isEn ? 'Directions' : 'Chỉ đường')
                  : 'OpenStreetMap',
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            _isRouting ? 'OSRM' : (isEn ? '$count places' : '$count địa danh'),
            style: TextStyle(color: colors.onSurfaceMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _metric(IconData icon, String label, String value) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return Column(
      children: [
        Icon(icon, color: colors.accent, size: 18),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(color: colors.onSurfaceMuted, fontSize: 10),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Color _categoryColor(LandmarkCategory category) {
    return switch (category) {
      LandmarkCategory.heritage => Colors.amber.shade700,
      LandmarkCategory.nature => Colors.green.shade600,
      LandmarkCategory.cuisine => Colors.red.shade600,
      LandmarkCategory.culture => Colors.deepOrange.shade600,
    };
  }
}
