import 'package:eshok_abarrotes/app/eshok_abarrotes_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra inicio y permite navegar entre secciones', (
    tester,
  ) async {
    await tester.pumpWidget(const EShokAbarrotesApp());
    await tester.pumpAndSettle();

    expect(find.text('eShokAbarrotes'), findsOneWidget);
    expect(find.text('Tu negocio, bajo control'), findsNothing);
    expect(find.text('VENTAS DE HOY'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);

    await tester.tap(find.text('Caja'));
    await tester.pumpAndSettle();

    expect(find.text('Aquí construiremos el punto de venta, el carrito, los pagos y los cortes de caja.'), findsOneWidget);

    await tester.tap(find.text('Inventario'));
    await tester.pumpAndSettle();

    expect(find.text('Aquí administraremos productos, códigos de barras, existencias y movimientos.'), findsOneWidget);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();

    expect(find.text('VENTAS DE HOY'), findsOneWidget);
  });
}
