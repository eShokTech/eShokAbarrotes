import 'package:eshok_abarrotes/app/eshok_abarrotes_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Finder navigationLabel(String label) {
    final navigationBar = find.byType(NavigationBar);
    final navigation = navigationBar.evaluate().isNotEmpty
        ? navigationBar
        : find.byType(NavigationRail);

    return find.descendant(
      of: navigation,
      matching: find.text(label),
    );
  }

  testWidgets('muestra inicio y permite navegar en teléfono', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EShokAbarrotesApp());
    await tester.pumpAndSettle();

    expect(find.text('eShokAbarrotes'), findsOneWidget);
    expect(find.text('VENTAS DE HOY'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(navigationLabel('Inicio'), findsOneWidget);

    await tester.tap(navigationLabel('Caja'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Aquí construiremos el punto de venta, el carrito, los pagos y los cortes de caja.',
      ),
      findsOneWidget,
    );

    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Aquí administraremos productos, códigos de barras, existencias y movimientos.',
      ),
      findsOneWidget,
    );

    await tester.tap(navigationLabel('Inicio'));
    await tester.pumpAndSettle();

    expect(find.text('VENTAS DE HOY'), findsOneWidget);
  });

  testWidgets('usa navegación lateral en tableta', (tester) async {
    tester.view.physicalSize = const Size(1024, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EShokAbarrotesApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    expect(navigationLabel('Inventario'), findsOneWidget);
  });

  testWidgets('conserva la sección activa al pausar y reanudar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const EShokAbarrotesApp());
    await tester.pumpAndSettle();

    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Aquí administraremos productos, códigos de barras, existencias y movimientos.',
      ),
      findsOneWidget,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(navigationLabel('Inventario'), findsOneWidget);
    expect(
      find.text(
        'Aquí administraremos productos, códigos de barras, existencias y movimientos.',
      ),
      findsOneWidget,
    );
  });

}
