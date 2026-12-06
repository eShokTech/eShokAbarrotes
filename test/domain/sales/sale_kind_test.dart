import 'package:flutter_test/flutter_test.dart';
import 'package:eshok_abarrotes/domain/sales/sale_kind.dart';

void main() {
  group('SaleLineDraft', () {
    test('una venta común no controla inventario', () {
      const line = SaleLineDraft(
        description: 'Producto sin registro',
        quantity: 2,
        unitPriceCents: 1250,
        kind: SaleKind.common,
      );

      expect(line.tracksInventory, isFalse);
      expect(line.productId, isNull);
      expect(line.lineTotalCents, 2500);
    });

    test('una partida de inventario conserva el producto asociado', () {
      const line = SaleLineDraft(
        description: 'Refresco',
        quantity: 1,
        unitPriceCents: 1800,
        productId: 'product-1',
        kind: SaleKind.inventory,
      );

      expect(line.tracksInventory, isTrue);
      expect(line.productId, 'product-1');
      expect(line.lineTotalCents, 1800);
    });
  });
}
