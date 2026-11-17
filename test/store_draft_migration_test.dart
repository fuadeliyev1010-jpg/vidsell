import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/models/store/my_store.dart';

void main() {
  test('migrates local fields missing from the server and keeps local title', () {
    final serverStore = MyStore.fromJson({
      'id': 'store-1',
      'name': 'Server name',
      'category': 'ELECTRONICS',
      'description': '',
      'phone': '',
      'workingHours': '',
      'status': 'APPLICATION',
      'isOpen': false,
    });
    const previous = StoreDraft(
      phoneNumber: '+994509999999',
      storeTitle: 'Local title',
      storeName: 'Old name',
      slogan: 'Local slogan',
      description: 'Local description',
      categoryNames: ['Elektronik', 'Araçlar'],
      city: 'Local city',
      address: 'Local address',
      email: 'local@example.test',
      mainPhone: '+994501111111',
      additionalPhones: ['+994502222222'],
      shortNumber: '4040',
    );

    final migrated = StoreDraft.fromStore(
      store: serverStore,
      previous: previous,
    );

    expect(migrated.storeName, 'Server name');
    expect(migrated.storeTitle, 'Local title');
    expect(migrated.slogan, 'Local slogan');
    expect(migrated.description, 'Local description');
    expect(migrated.categoryNames, ['Elektronik', 'Araçlar']);
    expect(migrated.city, 'Local city');
    expect(migrated.address, 'Local address');
    expect(migrated.email, 'local@example.test');
    expect(migrated.mainPhone, '+994501111111');
    expect(migrated.additionalPhones, ['+994502222222']);
    expect(migrated.shortNumber, '4040');
  });

  test('server values override legacy local draft values', () {
    final serverStore = MyStore.fromJson({
      'id': 'store-2',
      'name': 'Server name',
      'category': 'ELECTRONICS',
      'categories': ['ELECTRONICS', 'TRANSPORT'],
      'slogan': 'Server slogan',
      'description': 'Server description',
      'city': 'Baku',
      'address': 'Central district',
      'contactEmail': 'server@example.test',
      'phoneNumbers': [
        {'countryCode': '+994', 'phoneNumber': '501111111'},
      ],
      'shortNumber': '1234',
      'open24Hours': true,
      'workingHours': [],
      'status': 'ACTIVE',
      'open': true,
    });
    const previous = StoreDraft(
      phoneNumber: '+994509999999',
      storeTitle: 'Local title',
      storeName: 'Old name',
      slogan: 'Old slogan',
      description: 'Old description',
      categoryNames: ['Cosmetics'],
      city: 'Old city',
      address: 'Old address',
      email: 'old@example.test',
      mainPhone: '+994509999999',
      shortNumber: '9999',
    );

    final merged = StoreDraft.fromStore(store: serverStore, previous: previous);

    expect(merged.storeTitle, 'Local title');
    expect(merged.slogan, 'Server slogan');
    expect(merged.description, 'Server description');
    expect(merged.categoryNames, ['Elektronik', 'Araçlar']);
    expect(merged.city, 'Baku');
    expect(merged.address, 'Central district');
    expect(merged.email, 'server@example.test');
    expect(merged.mainPhone, '+994501111111');
    expect(merged.shortNumber, '1234');
    expect(merged.alwaysOpen, isTrue);
  });

  test('selected store coordinates survive draft migration and can clear', () {
    final serverStore = MyStore.fromJson({
      'id': 'store-3',
      'name': 'Server name',
      'category': 'ELECTRONICS',
      'description': '',
      'phone': '',
      'workingHours': '',
      'status': 'ACTIVE',
      'open': false,
      'latitude': 41.0082,
      'longitude': 28.9784,
    });

    final draft = StoreDraft.fromStore(store: serverStore);
    final cleared = draft.copyWith(clearLocation: true);

    expect(draft.latitude, 41.0082);
    expect(draft.longitude, 28.9784);
    expect(cleared.latitude, isNull);
    expect(cleared.longitude, isNull);
  });
}
