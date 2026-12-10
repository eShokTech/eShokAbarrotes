import 'package:drift/native.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:eshok_abarrotes/features/inventory/data/supplier_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late SupplierRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = SupplierRepository(database);
  });

  tearDown(() async => database.close());

  test('crea, edita y desactiva proveedores sin borrar su referencia', () async {
    final supplier = await repository.save(name: '  Mayoreo Centro  ', phone: '8991234567');
    expect(supplier.name, 'Mayoreo Centro');
    expect(supplier.phone, '8991234567');

    final edited = await repository.save(
      id: supplier.id, name: 'Mayoreo Centro SA', notes: 'Entrega semanal',
    );
    expect(edited.name, 'Mayoreo Centro SA');
    expect(edited.phone, isNull);
    expect(edited.notes, 'Entrega semanal');

    await repository.setActive(supplier.id, false);
    expect(await repository.list(), isEmpty);
    expect(await repository.list(includeInactive: true), hasLength(1));
  });

  test('rechaza proveedor sin nombre', () async {
    await expectLater(
      repository.save(name: '   '),
      throwsA(isA<SupplierValidationException>()),
    );
  });
}
