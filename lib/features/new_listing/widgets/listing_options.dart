import 'package:vidsell/features/discover/repositories/marketplace_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

mixin ListingOptionsState<T extends StatefulWidget> on State<T> {
  ListingOptions options = const ListingOptions();
  @override
  void initState() {
    super.initState();
    context.read<MarketplaceApi?>()?.options().then((result) {
      if (mounted) setState(() => options = result);
    });
  }
}

class TermSuggestions extends StatelessWidget {
  const TermSuggestions(this.controller, this.terms, {super.key});
  final TextEditingController controller;
  final List<String> terms;
  @override
  Widget build(BuildContext context) {
    if (terms.isEmpty) return const SizedBox.shrink();
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final text = value.text.trim().toLowerCase();
        final matches = terms
            .where(
              (s) => s.toLowerCase().contains(text) && s.toLowerCase() != text,
            )
            .take(12)
            .toList();
        if (matches.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: matches.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              label: Text(matches[i]),
              onPressed: () {
                final term = matches[i];
                controller.value = TextEditingValue(
                  text: term,
                  selection: TextSelection.collapsed(offset: term.length),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
