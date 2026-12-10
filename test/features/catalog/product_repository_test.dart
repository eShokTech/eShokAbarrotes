import 'package:drift/native.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:eshok_abarrotes/features/catalog/data/product_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late ProductRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = ProductRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('registra y recupera productos con importes exactos en centavos', () async {
    final product = await repository.save(
      name: 'Refresco de cola 600 ml',
      category: 'Bebidas',
      barcode: '7501234567890',
      sku: 'REF-600',
      costCents: 1200,
      priceCents: 1800,
      unit: 'pza',
      minimumStock: 6,
    );

    expect(product.name, 'Refresco de cola 600 ml');
    expect(product.category, 'Bebidas');
    expect(product.barcode, '7501234567890');
    expect(product.sku, 'REF-600');
    expect(product.costCents, 1200);
    expect(product.priceCents, 1800);
    expect(product.minimumStock, 6);
    expect(product.stockQuantity, 0);
  });

  test('busca por nombre, código de barras, SKU y categoría', () async {
    await repository.save(
      name: 'Agua natural',
      category: 'Bebidas',
      barcode: '7500000000001',
      sku: 'AGUA-1',
      costCents: 500,
      priceCents: 1000,
      unit: 'pza',
      minimumStock: 4,
    );

    expect(await repository.list(search: 'natural'), hasLength(1));
    expect(await repository.list(search: '7500000000001'), hasLength(1));
    expect(await repository.list(search: 'AGUA-1'), hasLength(1));
    expect(await repository.list(search: 'Bebidas'), hasLength(1));
    expect(await repository.list(search: 'no existe'), isEmpty);
  });

  test('rechaza códigos de barras y SKU duplicados', () async {
    await repository.save(
      name: 'Producto uno',
      category: 'Abarrotes',
      barcode: '7501111111111',
      sku: 'SKU-UNICO',
      costCents: 100,
      priceCents: 200,
      unit: 'pza',
      minimumStock: 0,
    );

    await expectLater(
      repository.save(
        name: 'Producto dos',
        category: 'Abarrotes',
        barcode: '7501111111111',
        costCents: 100,
        priceCents: 200,
        unit: 'pza',
        minimumStock: 0,
      ),
      throwsA(isA<ProductValidationException>()),
    );
    await expectLater(
      repository.save(
        name: 'Producto tres',
        category: 'Abarrotes',
        sku: 'SKU-UNICO',
        costCents: 100,
        priceCents: 200,
        unit: 'pza',
        minimumStock: 0,
      ),
      throwsA(isA<ProductValidationException>()),
    );
  });

  test('consulta por código de barras y excluye productos archivados', () async {
    final product = await repository.save(
      name: 'Leche entera 1 L',
      category: 'Lácteos',
      barcode: '7501234567890',
      costCents: 1800,
      priceCents: 2500,
      unit: 'pza',
      minimumStock: 2,
    );

    expect(
      (await repository.findByBarcode(' 7501234567890 '))?.id,
      product.id,
    );
    await repository.setActive(product.id, false);
    expect(await repository.findByBarcode('7501234567890'), isNull);
  });

  test('actualiza y archiva sin borrar el producto', () async {
    final product = await repository.save(
      name: 'Galletas',
      category: 'Dulces',
      costCents: 700,
      priceCents: 1000,
      unit: 'paquete',
      minimumStock: 3,
    );
    await repository.save(
      id: product.id,
      name: 'Galletas familiares',
      category: 'Dulces',
      costCents: 800,
      priceCents: 1300,
      unit: 'paquete',
      minimumStock: 5,
    );

    expect((await repository.findById(product.id))!.name, 'Galletas familiares');
    await repository.setActive(product.id, false);
    expect(await repository.list(), isEmpty);
    expect(await repository.list(includeInactive: true), hasLength(1));
  });


  test('asigna proveedor opcional y conserva productos como artículo general', () async {
    final now = DateTime.now().toUtc();
    await database.into(database.suppliers).insert(SuppliersCompanion.insert(
      id: 'supplier-1', name: 'Distribuidora Norte',
      createdAt: now, updatedAt: now,
    ));
    final assigned = await repository.save(
      name: 'Arroz 1 kg', category: 'Abarrotes', costCents: 2000,
      priceCents: 2800, unit: 'pza', minimumStock: 4,
      supplierId: 'supplier-1',
    );
    final general = await repository.save(
      name: 'Producto general', category: 'Varios', costCents: 100,
      priceCents: 200, unit: 'pza', minimumStock: 0,
    );

    expect(assigned.supplierId, 'supplier-1');
    expect(general.supplierId, isNull);
    await repository.save(
      id: assigned.id, name: 'Arroz 1 kg', category: 'Abarrotes',
      costCents: 2000, priceCents: 2800, unit: 'pza',
      minimumStock: 4,
    );
    expect((await repository.findById(assigned.id))!.supplierId, isNull);
  });

  test('convierte importes decimales a centavos sin usar double', () {
    expect(ProductRepository.parseMoneyToCents('12.50'), 1250);
    expect(ProductRepository.parseMoneyToCents('12,5'), 1250);
    expect(ProductRepository.parseMoneyToCents('0.09'), 9);
    expect(ProductRepository.parseMoneyToCents('12.345'), isNull);
    expect(ProductRepository.parseMoneyToCents('-2.00'), isNull);
  });
}
