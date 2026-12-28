import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/features/discover/repositories/city_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/data/turkey_cities.dart';
import 'package:vidsell/features/discover/models/city.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

Future<City?> showTurkeyCityPicker(
  BuildContext context, {
  String? selectedCity,
}) {
  return showModalBottomSheet<City>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColor.primaryColor,
    builder: (_) => _TurkeyCityPickerSheet(
      selectedCity: selectedCity,
      repository: context.read<CityRepository?>(),
    ),
  );
}

class _TurkeyCityPickerSheet extends StatefulWidget {
  const _TurkeyCityPickerSheet({this.selectedCity, this.repository});
  final CityRepository? repository;

  final String? selectedCity;

  @override
  State<_TurkeyCityPickerSheet> createState() => _TurkeyCityPickerSheetState();
}

class _TurkeyCityPickerSheetState extends State<_TurkeyCityPickerSheet> {
  final _searchController = TextEditingController();

  List<String> names = turkeyCities;
  @override
  void initState() {
    super.initState();
    widget.repository?.fetchCities().then((cities) {
      if (mounted && cities.isNotEmpty && _searchController.text.isEmpty) {
        setState(() => names = cities.map((c) => c.name).toList());
      }
    }, onError: (Object _) {});
  }

  List<String> get _visibleCities {
    final query = normalizeTurkishCity(_searchController.text);
    if (query.isEmpty) return names;
    return names
        .where((city) => normalizeTurkishCity(city).contains(query))
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cities = _visibleCities;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
        child: Column(
          children: [
            Container(
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.white38,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 14.h),
              child: Text(
                context.l10n.searchCity,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: context.l10n.searchCity,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      ),
                filled: true,
                fillColor: AppColor.bgSurfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            8.verticalSpace,
            Expanded(
              child: ListView.builder(
                itemCount: cities.length,
                itemBuilder: (context, index) {
                  final cityName = cities[index];
                  final selected =
                      normalizeTurkishCity(cityName) ==
                      normalizeTurkishCity(widget.selectedCity ?? '');
                  return ListTile(
                    title: Text(
                      cityName,
                      style: const TextStyle(color: Colors.white),
                    ),
                    trailing: selected
                        ? const Icon(Icons.check, color: AppColor.activeColor)
                        : null,
                    onTap: () => Navigator.of(context).pop(
                      City(
                        id: TurkishCityCatalog.normalize(cityName),
                        name: cityName,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
