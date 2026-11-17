import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_text_style.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/discover/models/city.dart';
import 'package:vidsell/features/discover/services/store_location_geocoder.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class StoreLocationPickerPage extends StatefulWidget {
  const StoreLocationPickerPage({
    super.key,
    required this.city,
    this.geocoder,
    this.initialPoint,
  });

  final City city;
  final StoreLocationGeocoder? geocoder;
  final LatLng? initialPoint;

  @override
  State<StoreLocationPickerPage> createState() =>
      _StoreLocationPickerPageState();
}

class _StoreLocationPickerPageState extends State<StoreLocationPickerPage> {
  final _mapController = MapController();
  late final StoreLocationGeocoder _geocoder;
  LatLng? _center;
  bool _isResolving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _geocoder = widget.geocoder ?? NominatimStoreLocationGeocoder();
    _loadCityCenter();
  }

  Future<void> _loadCityCenter() async {
    try {
      final point =
          widget.initialPoint ?? await _geocoder.findCityCenter(widget.city);
      if (mounted) setState(() => _center = point);
    } on StoreLocationException catch (error) {
      if (mounted) setState(() => _error = _localizedError(error.reason));
    }
  }

  String _localizedError(StoreLocationFailureReason reason) => switch (reason) {
    StoreLocationFailureReason.cityMismatch =>
      context.l10n.mapLocationOutsideCity,
    StoreLocationFailureReason.addressUnavailable =>
      context.l10n.mapLocationNoAddress,
    StoreLocationFailureReason.requestFailed =>
      context.l10n.mapGeocodingFailed,
  };

  Future<void> _confirmLocation() async {
    final point = _mapController.camera.center;
    setState(() {
      _isResolving = true;
      _error = null;
    });
    try {
      final result = await _geocoder.reverseGeocode(
        city: widget.city,
        point: point,
      );
      if (!mounted) return;
      context.goBack(result);
    } on StoreLocationException catch (error) {
      if (mounted) setState(() => _error = _localizedError(error.reason));
    } finally {
      if (mounted) setState(() => _isResolving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = _center;
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: AppBar(
        backgroundColor: AppColor.primaryColor,
        title: Text(
          context.l10n.mapChooseAddress,
          style: AppTextStyle.primaryText.copyWith(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: center == null
          ? _error == null
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColor.activeColor,
                    ),
                  )
                : Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.r),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppTextStyle.mutedText,
                      ),
                    ),
                  )
          : Column(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 14,
                          onPositionChanged: (camera, hasGesture) {
                            if (hasGesture) _center = camera.center;
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'az.vidsell.app',
                            maxNativeZoom: 19,
                          ),
                          RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution(
                                context.l10n.mapAttribution,
                              ),
                            ],
                          ),
                        ],
                      ),
                      IgnorePointer(
                        child: Icon(
                          Icons.location_pin,
                          color: AppColor.activeColor,
                          size: 44.sp,
                          shadows: const [
                            Shadow(color: Colors.black87, blurRadius: 5),
                          ],
                        ),
                      ),
                      if (_error != null)
                        Positioned(
                          top: 12.h,
                          left: 12.w,
                          right: 12.w,
                          child: Material(
                            color: const Color(0xFF32161B),
                            borderRadius: BorderRadius.circular(10.r),
                            child: Padding(
                              padding: EdgeInsets.all(12.r),
                              child: Text(
                                _error!,
                                style: const TextStyle(color: Colors.white),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
                  child: SizedBox(
                    width: double.infinity,
                    height: 46.h,
                    child: ElevatedButton(
                      onPressed: _isResolving ? null : _confirmLocation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.activeColor,
                      ),
                      child: _isResolving
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(context.l10n.mapUseThisLocation),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
