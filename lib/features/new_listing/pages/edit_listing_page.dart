import 'package:vidsell/features/new_listing/widgets/listing_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/new_listing/repositories/listing_repository.dart';
import 'package:vidsell/features/new_listing/widgets/listing_photos.dart';
import 'package:vidsell/features/new_listing/widgets/listing_price_section.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/product_condition.dart';
import 'package:vidsell/models/product/product.dart';

String conditionName(BuildContext context, ProductCondition value) =>
    switch (value) {
      ProductCondition.newCondition => context.l10n.newCondition,
      ProductCondition.used => context.l10n.usedCondition,
      ProductCondition.likeNew => context.l10n.marketLikeNew,
      ProductCondition.forParts => context.l10n.marketParts,
      ProductCondition.unknown => context.l10n.productCondition,
    };

class EditListingPage extends StatefulWidget {
  const EditListingPage({super.key, required this.product});
  final Product product;
  @override
  State<EditListingPage> createState() => _EditListingPageState();
}

class _EditListingPageState extends State<EditListingPage>
    with ListingOptionsState<EditListingPage> {
  late final brand = TextEditingController(text: p.brand);
  late final model = TextEditingController(text: p.model);
  @override
  void dispose() {
    brand.dispose();
    model.dispose();
    super.dispose();
  }

  final form = GlobalKey<FormState>();
  late final p = widget.product;
  late final photos = [...p.imageUrls];
  late ProductCondition? condition = p.condition == ProductCondition.unknown
      ? null
      : p.condition;
  late final fields = <String, String>{
    'title': p.title,
    'price': p.price.toString(),
    'description': p.description,
    'city': p.city ?? '',
    'brand': p.brand,
    'model': p.model,
    'color': p.color,
    'storage': p.storage,
  };
  bool saving = false;
  Future<void> submit() async {
    if (saving || !form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() => saving = true);
    try {
      await context.read<ListingRepository>().updateListing(
        p,
        ListingEdit(
          title: fields['title']!,
          price: parseListingPrice(fields['price']!)!,
          description: fields['description']!,
          city: fields['city']!,
          brand: fields['brand']!,
          model: fields['model']!,
          color: fields['color']!,
          storage: fields['storage']!,
          photos: List.unmodifiable(photos),
          condition: condition,
        ),
      );
      if (mounted) context.goBack(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(e))),
      );
    }
  }

  Widget field(String key, String label, int limit, {bool required = false}) {
    final price = key == 'price';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: key == 'brand'
            ? brand
            : key == 'model'
            ? model
            : null,
        initialValue: key == 'brand' || key == 'model' ? null : fields[key],
        maxLines: key == 'description' ? 4 : 1,
        maxLength: limit,
        keyboardType: price
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        inputFormatters: price ? [const ListingPriceInputFormatter()] : null,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
        validator: (text) {
          if (price) {
            final amount = parseListingPrice(text ?? '');
            if (amount == null || !amount.isFinite || amount < 0.01) {
              return context.l10n.listingPriceMustBePositive;
            }
          }
          return required && (text ?? '').trim().isEmpty
              ? context.l10n.fillRequiredFields
              : null;
        },
        onSaved: (text) => fields[key] = text!.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        backgroundColor: AppColor.primaryColor,
        appBar: AppBar(
          title: Text(l.listingEdit),
          backgroundColor: AppColor.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: saving,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field('title', l.listingTitle, 200, required: true),
                    field('price', '${l.price} (${p.currency})', 24),
                    field(
                      'description',
                      l.listingDescription,
                      10000,
                      required: true,
                    ),
                    field('city', l.productCity, 100, required: true),
                    DropdownButtonFormField<ProductCondition>(
                      initialValue: condition,
                      decoration: InputDecoration(
                        labelText: l.productCondition,
                        border: const OutlineInputBorder(),
                      ),
                      dropdownColor: AppColor.bgSurfaceColor,
                      style: const TextStyle(color: Colors.white),
                      items: [
                        for (final c in {...options.conditions, ?condition})
                          if (c != ProductCondition.unknown)
                            DropdownMenuItem(
                              value: c,
                              child: Text(conditionName(context, c)),
                            ),
                      ],
                      onChanged: (v) => condition = v,
                    ),
                    const SizedBox(height: 14),
                    field('brand', l.productBrand, 100),
                    TermSuggestions(brand, options.brands),
                    field('model', l.productModel, 100),
                    TermSuggestions(model, options.models),
                    field('color', l.productColor, 50),
                    field('storage', l.productMemory, 50),
                    ListingPhotos(
                      photos: photos,
                      onAdd: (path) => setState(() => photos.add(path)),
                      onRemove: (i) => setState(() => photos.removeAt(i)),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: saving ? null : submit,
                      child: Text(saving ? l.submitting : l.saveChanges),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
