import 'package:eshok_abarrotes/app/eshok_abarrotes_app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Finder navigationLabel(String label) {
    return find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );
  }

  testWidgets('muestra inicio y permite navegar entre secciones', (
    tester,
  ) async {
    await tester.pumpWidget(const EShokAbarrotesApp());
    await tester.pumpAndSettle();

    expect(find.text('eShokAbarrotes'), findsOneWidget);
    expect(find.text('VENTAS DE HOY'), findsOneWidget);
    expect(navigationLabel('Inicio'), findsOneWidget);

    await tester.tap(navigationLabel('Caja'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Aquí construiremos el punto de venta, el carrito, los pagos y los cortes de caja.',
      ),
      findsOneWidget,
    );
    expect(navigationLabel('Caja'), findsOneWidget);

    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Aquí administraremos productos, códigos de barras, existencias y movimientos.',
      ),
      findsOneWidget,
    );
    expect(navigationLabel('Inventario'), findsOneWidget);

    await tester.tap(navigationLabel('Inicio'));
    await tester.pumpAndSettle();

    expect(find.text('VENTAS DE HOY'), findsOneWidget);
    expect(navigationLabel('Inicio'), findsOneWidget);
  });
}
