import 'package:vidsell/features/discover/repositories/marketplace_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/services/location_permission_service.dart';
import 'package:vidsell/features/discover/utils/product_localization.dart';
import 'package:vidsell/features/discover/widgets/map_view.dart';
import 'package:vidsell/features/home/repositories/listing_detail_repository.dart';
import 'package:vidsell/features/home/widgets/product_details_sheet.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/product/product.dart';

class NearbyPage extends StatefulWidget {
  const NearbyPage({super.key, this.locate});
  final Future<LatLng?> Function()? locate;
  @override
  State<NearbyPage> createState() => _NearbyPageState();
}

class _NearbyPageState extends State<NearbyPage> {
  late final api = context.read<MarketplaceApi>();
  LatLng? center;
  final items = <String, Product>{};
  List<Product>? pins;
  int radius = 25, page = 0;
  bool loading = true, more = false, opening = false;
  Object? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<LatLng?> location() async {
    if (widget.locate != null) return widget.locate!();
    final service = LocationPermissionService();
    if (!await Permission.locationWhenInUse.isGranted) {
      if (!(await service.requestPermission()).isGranted) return null;
    }
    return service.getCurrentLocation();
  }

  Future<void> load({bool append = false}) async {
    setState(() {
      loading = true;
      error = null;
      if (!append) {
        page = 0;
        more = false;
        items.clear();
        pins = null;
      }
    });
    try {
      center ??= await location();
      if (!mounted || center == null) return;
      if (!append) loadPins(center!, radius);
      final result = await api.nearby(center!, radius, page);
      if (!mounted) return;
      final count = items.length;
      for (final product in result.items) {
        if (product.id.isNotEmpty) items[product.id] = product;
      }
      page++;
      more = !result.last && page < result.totalPages && items.length > count;
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> loadPins(LatLng point, int km) async {
    try {
      final result = await api.pins(point, km);
      if (mounted && radius == km && center == point) {
        setState(() => pins = result);
      }
    } catch (_) {
      // Keep showing the coordinates from the nearby pages.
    }
  }

  Future<void> open(Product item) async {
    if (opening) return;
    setState(() => opening = true);
    try {
      final product =
          items[item.id] ??
          await context.read<ListingDetailRepository>().fetchListing(item.id);
      if (!mounted || product.id != item.id) return;
      await showProductDetailsSheet(context, listing: product);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.localizedApiError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final point = center;
    final products = items.values.toList();
    final markers =
        pins ??
        products
            .where(
              (p) =>
                  p.latitude != null &&
                  p.longitude != null &&
                  p.latitude!.abs() <= 90 &&
                  p.longitude!.abs() <= 180,
            )
            .toList();
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: AppBar(
        backgroundColor: AppColor.primaryColor,
        foregroundColor: Colors.white,
        title: Text(l.nearby),
        actions: [
          IconButton(
            onPressed: loading
                ? null
                : () {
                    center = null;
                    load();
                  },
            icon: const Icon(Icons.my_location),
            tooltip: l.nearby,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final km in [5, 25, 50, 100])
                  ChoiceChip(
                    label: Text('$km km'),
                    selected: radius == km,
                    onSelected: loading
                        ? null
                        : (selected) {
                            if (selected) {
                              radius = km;
                              load();
                            }
                          },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (point != null && markers.isNotEmpty)
              ListingMapView(
                key: ValueKey((point, radius)),
                listings: markers,
                initialCenter: point,
                initialZoom: switch (radius) {
                  5 => 11.5,
                  25 => 9.3,
                  50 => 8.3,
                  _ => 7.3,
                },
                height: 295,
                showExpandButton: false,
                onListingSelected: open,
              ),
            if (opening) const LinearProgressIndicator(),
            for (final p in products)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  p.title,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  [
                    p.formattedPrice,
                    if (p.distanceKm != null)
                      '${p.distanceKm!.toStringAsFixed(1)} km',
                  ].join(' · '),
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: Colors.white70,
                ),
                onTap: () => open(p),
              ),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (point == null) ...[
              Text(
                l.nearbyUnavailable,
                style: const TextStyle(color: Colors.white70),
              ),
              TextButton(
                onPressed: openAppSettings,
                child: Text(l.settingsTitle),
              ),
              TextButton(onPressed: () => load(), child: Text(l.retry)),
            ] else if (error != null) ...[
              Text(
                l.localizedApiError(error!),
                style: const TextStyle(color: Colors.white70),
              ),
              TextButton(
                onPressed: () => load(append: page > 0),
                child: Text(l.retry),
              ),
            ] else if (more)
              TextButton(
                onPressed: () => load(append: true),
                child: Text(l.showMore),
              )
            else if (products.isEmpty)
              Center(
                child: Text(
                  l.noResults,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
