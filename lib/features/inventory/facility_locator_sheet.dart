/// Interactive Location-Aware GPS Map & Nearest Warehouse Facility Locator.
/// Uses native Android GPS via [DeviceFeaturesService.getCurrentLocation] and
/// pure Dart Haversine calculations ([GeoDistance]) without adding third-party
/// pubspec plugins (preserving Gate 4 / AGP 9.1.1 stability).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/domain/geo_distance.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../services/device_features_service.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../views/components/glass_button.dart';
import '../../views/components/glass_card.dart';
import '../../views/components/glass_ui_kit.dart';
import '../../views/components/status_chip.dart';

Future<void> showFacilityLocatorSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final surface = Theme.of(ctx).brightness == Brightness.dark
          ? AppColors.darkModalSurface
          : AppColors.lightModalSurface;
      return DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
          ),
          child: _FacilityLocatorBody(scrollController: scrollCtrl),
        ),
      );
    },
  );
}

class _FacilityLocatorBody extends StatefulWidget {
  final ScrollController scrollController;

  const _FacilityLocatorBody({required this.scrollController});

  @override
  State<_FacilityLocatorBody> createState() => _FacilityLocatorBodyState();
}

class _FacilityLocatorBodyState extends State<_FacilityLocatorBody> {
  bool _locating = false;
  DeviceLocationSnapshot? _gpsSnapshot;
  bool _gpsAttempted = false;
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _requestGpsFix();
      }
    });
  }

  Future<void> _requestGpsFix() async {
    if (_locating) return;
    setState(() => _locating = true);
    final deviceFeatures = context.read<DeviceFeaturesService>();
    final snapshot = await deviceFeatures.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _gpsAttempted = true;
      _gpsSnapshot = snapshot;
    });
  }

  @override
  Widget build(BuildContext context) {
    final invVm = context.watch<InventoryViewModel>();
    final brightness = Theme.of(context).brightness;
    final primary = AppColors.primaryFor(brightness);

    final geolocatedLocations = invVm.locations
        .where((l) => l.latitude != null && l.longitude != null)
        .toList();

    // Determine effective anchor: real live GPS when available, else workspace reference centroid.
    double? anchorLat = _gpsSnapshot?.latitude;
    double? anchorLng = _gpsSnapshot?.longitude;
    final isLiveGps = _gpsSnapshot != null;

    if (anchorLat == null && geolocatedLocations.isNotEmpty) {
      // Offset slightly from first facility so reference view demonstrates non-zero distance clearly.
      anchorLat = geolocatedLocations.first.latitude! - 0.0025;
      anchorLng = geolocatedLocations.first.longitude! - 0.0020;
    }

    final ranked = (anchorLat != null && anchorLng != null)
        ? GeoDistance.rankNearestFacilities(
            userLat: anchorLat,
            userLng: anchorLng,
            locations: geolocatedLocations,
            warehouses: invVm.warehouses,
            balances: invVm.allBalances,
          )
        : const <FacilityProximity>[];

    final nearest = ranked.isNotEmpty ? ranked.first : null;
    final selected =
        ranked.where((f) => f.location.id == _selectedLocationId).firstOrNull ??
        nearest;

    return ListView(
      controller: widget.scrollController,
      padding: AppSpacing.paddingMd,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GPS Facility Map & Nearest Locator',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${geolocatedLocations.length} geolocated storage facilit${geolocatedLocations.length == 1 ? 'y' : 'ies'} in active workspace',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassCard(
          padding: AppSpacing.paddingSm,
          child: Row(
            children: [
              Icon(
                isLiveGps ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
                color: isLiveGps ? AppColors.successGreen : AppColors.warningOrange,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _locating
                          ? 'Acquiring Android GPS fix...'
                          : isLiveGps
                          ? 'Live GPS (${_gpsSnapshot!.provider.toUpperCase()})'
                          : _gpsAttempted
                          ? 'Workspace Reference (GPS unavailable on host)'
                          : 'Initializing GPS...',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (anchorLat != null && anchorLng != null)
                      Text(
                        '${anchorLat.toStringAsFixed(5)}, ${anchorLng.toStringAsFixed(5)}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
              GlassButton(
                label: _locating ? 'Locating...' : 'Refresh GPS',
                icon: Icons.my_location_rounded,
                isPrimary: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                onPressed: _locating ? null : _requestGpsFix,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (ranked.isEmpty)
          const GlassEmptyState(
            icon: Icons.location_off_outlined,
            title: 'No Geolocated Facilities Yet',
            message:
                'Add a Storage Location with GPS coordinates from the Inventory tab to visualize facilities on the map.',
          )
        else ...[
          // Interactive GPS Coordinate Map Canvas
          GlassCard(
            padding: AppSpacing.paddingSm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.map_outlined, size: 18, color: primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Interactive Facility Coordinate Map',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    StatusChip(
                      label: 'Nearest: ${nearest!.formattedDistance}',
                      type: StatusChipType.fresh,
                      icon: Icons.near_me_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: AppRadius.borderRadiusMd,
                  child: SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _FacilityMapPainter(
                        userLat: anchorLat!,
                        userLng: anchorLng!,
                        facilities: ranked,
                        selectedId: selected?.location.id,
                        brightness: brightness,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 4,
                  children: [
                    _LegendDot(
                      color: primary,
                      label: isLiveGps ? 'Your GPS Position' : 'Reference Point',
                    ),
                    const _LegendDot(
                      color: AppColors.successGreen,
                      label: 'Nearest Facility',
                    ),
                    const _LegendDot(
                      color: AppColors.warningOrange,
                      label: 'Other Facilities',
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (selected != null) ...[
            const SizedBox(height: AppSpacing.md),
            GlassCard(
              padding: AppSpacing.paddingMd,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warehouse_outlined,
                        color: AppColors.successGreen,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          selected.location.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      StatusChip(
                        label: selected.location.id == nearest.location.id
                            ? '#1 NEAREST'
                            : selected.compassDirection,
                        type: selected.location.id == nearest.location.id
                            ? StatusChipType.fresh
                            : StatusChipType.info,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${selected.warehouse?.name ?? selected.location.warehouseId} • '
                    'Code: ${selected.location.code} • '
                    '${selected.formattedDistance} ${selected.compassDirection}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Coordinates: ${selected.location.latitude!.toStringAsFixed(5)}, '
                    '${selected.location.longitude!.toStringAsFixed(5)} • '
                    '${selected.skuRowCount} active stock row(s)',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const GlassSectionHeader(
            title: 'Nearest Facilities (Haversine Ranked)',
            subtitle: 'Tap any facility to highlight it on the GPS map',
          ),
          const SizedBox(height: AppSpacing.xs),
          ...ranked.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            final isNearest = idx == 0;
            final isSelected = selected?.location.id == item.location.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: GlassCard(
                padding: AppSpacing.paddingSm,
                onTap: () =>
                    setState(() => _selectedLocationId = item.location.id),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: isNearest
                          ? AppColors.successGreen.withValues(alpha: 0.18)
                          : primary.withValues(alpha: 0.14),
                      child: Text(
                        '#${idx + 1}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isNearest ? AppColors.successGreen : primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.location.name,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                          ),
                          Text(
                            '${item.warehouse?.name ?? item.location.warehouseId} • '
                            '${item.skuRowCount} stock row(s) • '
                            '${item.location.latitude!.toStringAsFixed(4)}, '
                            '${item.location.longitude!.toStringAsFixed(4)}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    StatusChip(
                      label: '${item.formattedDistance} ${item.compassDirection}',
                      type: isNearest
                          ? StatusChipType.fresh
                          : StatusChipType.info,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _FacilityMapPainter extends CustomPainter {
  final double userLat;
  final double userLng;
  final List<FacilityProximity> facilities;
  final String? selectedId;
  final Brightness brightness;

  const _FacilityMapPainter({
    required this.userLat,
    required this.userLng,
    required this.facilities,
    required this.selectedId,
    required this.brightness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [const Color(0xFF0E1B2E), const Color(0xFF152942)]
            : [const Color(0xFFEAF4FF), const Color(0xFFD8ECFF)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle coordinate grid
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : AppColors.primaryBlue)
          .withValues(alpha: isDark ? 0.08 : 0.12)
      ..strokeWidth = 1;
    const gridSteps = 5;
    for (int i = 1; i < gridSteps; i++) {
      final x = size.width * i / gridSteps;
      final y = size.height * i / gridSteps;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Compute bounding box containing user + all facilities with padding
    double minLat = userLat;
    double maxLat = userLat;
    double minLng = userLng;
    double maxLng = userLng;
    for (final f in facilities) {
      final lat = f.location.latitude!;
      final lng = f.location.longitude!;
      if (lat < minLat) minLat = lat;
      if (lat > maxLat) maxLat = lat;
      if (lng < minLng) minLng = lng;
      if (lng > maxLng) maxLng = lng;
    }

    final spanLat = math.max(maxLat - minLat, 0.004) * 1.45;
    final spanLng = math.max(maxLng - minLng, 0.004) * 1.45;
    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;

    Offset project(double lat, double lng) {
      final nx = 0.5 + (lng - centerLng) / spanLng;
      final ny = 0.5 - (lat - centerLat) / spanLat;
      const pad = 28.0;
      return Offset(
        pad + nx.clamp(0.0, 1.0) * (size.width - pad * 2),
        pad + ny.clamp(0.0, 1.0) * (size.height - pad * 2),
      );
    }

    final userPt = project(userLat, userLng);

    // Concentric radar rings around user GPS point
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.primaryFor(brightness).withValues(alpha: 0.22)
      ..strokeWidth = 1;
    for (final r in [28.0, 58.0, 92.0]) {
      canvas.drawCircle(userPt, r, ringPaint);
    }

    // Draw connecting line to nearest (or selected) facility
    final focusFacility =
        facilities.where((f) => f.location.id == selectedId).firstOrNull ??
        (facilities.isNotEmpty ? facilities.first : null);
    if (focusFacility != null) {
      final targetPt = project(
        focusFacility.location.latitude!,
        focusFacility.location.longitude!,
      );
      final linePaint = Paint()
        ..color = AppColors.successGreen.withValues(alpha: 0.75)
        ..strokeWidth = 2.0;
      canvas.drawLine(userPt, targetPt, linePaint);
    }

    // Draw facility pins + short labels
    for (int i = 0; i < facilities.length; i++) {
      final f = facilities[i];
      final pt = project(f.location.latitude!, f.location.longitude!);
      final isNearest = i == 0;
      final isSelected = f.location.id == selectedId;
      final pinColor = isNearest
          ? AppColors.successGreen
          : AppColors.warningOrange;

      if (isSelected) {
        canvas.drawCircle(
          pt,
          14,
          Paint()..color = pinColor.withValues(alpha: 0.24),
        );
      }
      canvas.drawCircle(pt, 7, Paint()..color = pinColor);
      canvas.drawCircle(
        pt,
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white
          ..strokeWidth = 2,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${f.location.code} (${f.formattedDistance})',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 140);
      final labelX = (pt.dx + 10).clamp(4.0, size.width - tp.width - 4.0);
      final labelY = (pt.dy - 14).clamp(4.0, size.height - tp.height - 4.0);
      tp.paint(canvas, Offset(labelX, labelY));
    }

    // Draw User GPS beacon on top
    final userColor = AppColors.primaryFor(brightness);
    canvas.drawCircle(
      userPt,
      15,
      Paint()..color = userColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(userPt, 7.5, Paint()..color = userColor);
    canvas.drawCircle(
      userPt,
      7.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.white
        ..strokeWidth = 2.2,
    );
  }

  @override
  bool shouldRepaint(covariant _FacilityMapPainter oldDelegate) =>
      oldDelegate.userLat != userLat ||
      oldDelegate.userLng != userLng ||
      oldDelegate.selectedId != selectedId ||
      oldDelegate.brightness != brightness ||
      oldDelegate.facilities.length != facilities.length;
}
