import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/store.dart';

void main() {
  test('parses Store with optional fields and exposes display getters', () {
    final store = Store.fromJson({
      'id': 'seller-1',
      'name': 'Demo Store',
      'category': 'ELECTRONICS',
      'logoUrl': 'https://example.com/logo.png',
      'description': 'About',
      'phone': '+994500000000',
      'workingHours': '09:00-18:00',
      'status': 'ACTIVE',
      'isOpen': true,
      'openUntil': '18:00',
      'stats': {'products': 3, 'views': 20, 'followers': 4},
    });

    expect(store.displayName, 'Demo Store');
    expect(store.categoryDisplay, 'ELECTRONICS');
    expect(store.phoneDisplay, '+994500000000');
    expect(store.workingHoursDisplay, '09:00-18:00');
    expect(store.statusDisplay, 'ACTIVE');
    expect(store.stats?.products, 3);
    expect(store.isOpen, isTrue);
  });

  test('parses Store and MyStore without optional fields', () {
    final store = Store.fromJson({'id': 'seller-1', 'name': 'Store'});
    final myStore = MyStore.fromJson({
      'name': 'My Store',
      'category': 'SERVICES',
      'description': '',
      'phone': '',
      'workingHours': '',
      'status': 'APPLICATION',
      'isOpen': false,
    });

    expect(store.logoUrl, isNull);
    expect(store.stats, isNull);
    expect(store.displayName, 'Store');
    expect(myStore.logoUrl, isNull);
    expect(myStore.rejectionReason, isNull);
    expect(myStore.displayName, 'My Store');
    expect(myStore.statusDisplay, 'APPLICATION');
    expect(myStore.isOpen, isFalse);
  });

  test('parses the documented public storefront seller profile shape', () {
    final store = Store.fromJson({
      'id': 'seller-2',
      'fullName': 'Həsən Məmmədov',
      'avatarUrl': 'https://example.com/avatar.png',
      'createdAt': '2026-01-15T10:00:00Z',
      'stats': {'products': 48, 'views': 24561, 'followers': 71},
    });

    expect(store.id, 'seller-2');
    expect(store.displayName, 'Həsən Məmmədov');
    expect(store.logoUrl, 'https://example.com/avatar.png');
    expect(store.isOpen, isNull);
    expect(store.phoneDisplay, isEmpty);
    expect(store.stats?.products, 48);
  });

  test('round-trips extended store fields and structured phone numbers', () {
    final json = {
      'id': 'store-3',
      'name': 'Extended Store',
      'category': 'ELECTRONICS',
      'categories': ['ELECTRONICS', 'TRANSPORT'],
      'slogan': 'A slogan',
      'description': 'Store details',
      'logoUrl': '/uploads/logo.png',
      'bannerUrl': '/uploads/banner.png',
      'city': 'Baku',
      'address': 'Central district',
      'legalTitle': 'Example legal title',
      'contactEmail': 'store@example.test',
      'phoneNumbers': [
        {'countryCode': '+994', 'phoneNumber': '501234567'},
        {'countryCode': '+90', 'phoneNumber': '5321234567'},
      ],
      'shortNumber': '1234',
      'open24Hours': false,
      'workingHours': [
        {'day': 'MONDAY', 'opens': '09:00', 'closes': '18:00'},
      ],
      'open': true,
      'status': 'ACTIVE',
    };

    final store = MyStore.fromJson(json);

    expect(store.categories, ['ELECTRONICS', 'TRANSPORT']);
    expect(store.slogan, 'A slogan');
    expect(store.city, 'Baku');
    expect(store.address, 'Central district');
    expect(store.legalTitle, 'Example legal title');
    expect(store.contactEmail, 'store@example.test');
    expect(store.phoneNumbers.map((phone) => phone.fullNumber), [
      '+994501234567',
      '+905321234567',
    ]);
    expect(store.shortNumber, '1234');
    expect(store.workingHourEntries.single.day, 'MONDAY');
    expect(store.toJson()['phoneNumbers'], [
      {'countryCode': '+994', 'phoneNumber': '501234567'},
      {'countryCode': '+90', 'phoneNumber': '5321234567'},
    ]);
    expect(store.toJson()['legalTitle'], 'Example legal title');
  });
}
