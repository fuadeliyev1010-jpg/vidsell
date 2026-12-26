import 'package:flutter/foundation.dart';

class ListingRefreshNotifier extends ChangeNotifier {
  ListingRefreshNotifier._();

  static final ListingRefreshNotifier instance = ListingRefreshNotifier._();

  void refresh() => notifyListeners();
}
