import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:eshok_abarrotes/app/eshok_abarrotes_app.dart';
import 'package:eshok_abarrotes/data/local/app_database.dart';
import 'package:eshok_abarrotes/data/local/app_database_provider.dart';
import 'package:eshok_abarrotes/features/auth/domain/auth_policy.dart';
import 'package:eshok_abarrotes/features/auth/providers/auth_providers.dart';
import 'package:eshok_abarrotes/features/catalog/data/product_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _testPinSalt = createSalt();
final _testPinHash = derivePinHash('123456', _testPinSalt);

Future<AppDatabase> createDatabase({bool configured = true}) async {
  final database = AppDatabase.forTesting(NativeDatabase.memory());
  if (configured) {
    final now = DateTime.utc(2026, 12, 6);
    await database.into(database.businessSettings).insert(
      BusinessSettingsCompanion.insert(
        installationId: '12345678-1234-4234-8234-123456789012',
        businessId: '22345678-1234-4234-8234-123456789012',
        businessName: 'Abarrotes de prueba',
        onboardingCompleted: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await database.into(database.appUsers).insert(
      AppUsersCompanion.insert(
        id: '32345678-1234-4234-8234-123456789012',
        displayName: 'Propietario de prueba',
        username: 'propietario',
        pinSalt: _testPinSalt,
        pinHash: _testPinHash,
        role: UserRole.administrator.name,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
  return database;
}

Future<AuthSession> pumpApp(WidgetTester tester, AppDatabase database) async {
  final users = await database.select(database.appUsers).get();
  final session = AuthSession();
  if (users.isNotEmpty) {
    session.signIn(users.first);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        authSessionProvider.overrideWith((ref) => session),
      ],
      child: const EShokAbarrotesApp(),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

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

  testWidgets('una instalación nueva solicita configurar la tienda', (
    tester,
  ) async {
    final database = await createDatabase(configured: false);
    addTearDown(database.close);

    final session = await pumpApp(tester, database);

    expect(find.text('¡Vamos a preparar tu negocio!'), findsOneWidget);
    expect(find.text('Configura tu tienda'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Mi Tiendita');
    await tester.scrollUntilVisible(
      find.text('Guardar y continuar'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Guardar y continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Crea la cuenta del Administrador'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Propietario');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.text('Crear Administrador'));
    await tester.pump();
    expect(find.text('Creando cuenta...'), findsOneWidget);

    // derivePinHashAsync usa Isolate.run. pumpAndSettle no espera tareas
    // de aislamiento si no hay un frame pendiente, así que esperamos la
    // confirmación real de la transacción fuera del reloj falso del tester.
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (DateTime.now().isBefore(deadline)) {
        final users = await database.select(database.appUsers).get();
        if (users.isNotEmpty) return;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();

    final createdUsers = await database.select(database.appUsers).get();
    expect(createdUsers, hasLength(1));
    expect(session.isAuthenticated, isTrue);
    expect(find.text('VENTAS DE HOY'), findsOneWidget,
        reason: 'La sesión autenticada debe abrir Inicio después del alta.');
    final settings = await database.select(database.businessSettings).getSingle();
    expect(settings.businessName, 'Mi Tiendita');
    expect(settings.onboardingCompleted, isTrue);
    expect(settings.installationId, isNotEmpty);
    expect(settings.businessId, isNotEmpty);
    expect(settings.updateChannel, 'development');
  });

  testWidgets('muestra inicio y permite navegar en teléfono', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = await createDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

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
        'Existencias',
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
    final database = await createDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    expect(navigationLabel('Inventario'), findsOneWidget);
  });

  testWidgets('abre ajustes y permite editar la tienda', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = await createDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    await tester.tap(find.byTooltip('Configuración de la tienda'));
    await tester.pumpAndSettle();

    expect(find.text('Configuración de la tienda'), findsOneWidget);
    expect(find.text('Región y cantidades'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre comercial'),
      'Tienda actualizada',
    );
    final saveButton = find.text('Guardar cambios');
    await tester.scrollUntilVisible(
      saveButton,
      300,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ).first,
    );
    expect(saveButton, findsOneWidget);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(saveButton).overlaps(
        tester.getRect(find.byType(Scaffold).last),
      ),
      isTrue,
    );
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final settings = await database.select(database.businessSettings).getSingle();
    expect(settings.businessName, 'Tienda actualizada');
    expect(find.text('VENTAS DE HOY'), findsOneWidget);
  });

  testWidgets('conserva la sección activa al pausar y reanudar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = await createDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);

    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Existencias',
      ),
      findsOneWidget,
    );

    // Flutter 3.50 valida la secuencia completa del ciclo de vida:
    // resumed -> inactive -> hidden -> paused -> hidden -> inactive -> resumed.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Existencias',
      ),
      findsOneWidget,
    );
  });

  testWidgets('el alta de producto abre una pantalla integrada y permite regresar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = await createDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Agregar producto'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Guardar producto'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Guardar producto'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Guardar producto'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('Existencias'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guarda un producto desde el formulario integrado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = await createDatabase();
    addTearDown(database.close);

    await pumpApp(tester, database);
    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar producto'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Arroz 1 kg');
    await tester.enterText(fields.at(1), 'Granos');
    await tester.enterText(fields.at(4), '18.50');
    await tester.enterText(fields.at(5), '25.00');
    await tester.enterText(fields.at(6), '3');
    await tester.scrollUntilVisible(
      find.text('Guardar producto'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Guardar producto'));
    await tester.pumpAndSettle();

    final saved = await database.select(database.products).getSingle();
    expect(saved.name, 'Arroz 1 kg');
    expect(saved.barcode, isNull);
    expect(saved.costCents, 1850);
    expect(saved.priceCents, 2500);
    expect(saved.minimumStock, 3);
    expect(find.text('Existencias'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el checador consulta precios desde el catálogo local', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = await createDatabase();
    addTearDown(database.close);
    await ProductRepository(database).save(
      name: 'Leche entera 1 L',
      category: 'Lácteos',
      barcode: '7501234567890',
      costCents: 1800,
      priceCents: 2500,
      unit: 'pza',
      minimumStock: 2,
    );

    await pumpApp(tester, database);
    await tester.tap(navigationLabel('Inventario'));
    await tester.pumpAndSettle();
    final priceChecker = find.text('Checador de precios');
    await tester.scrollUntilVisible(
      priceChecker,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(priceChecker);
    await tester.pumpAndSettle();
    await tester.tap(priceChecker);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) => widget is TextField &&
            widget.decoration?.labelText == 'Código de barras',
      ),
      '7501234567890',
    );
    await tester.tap(find.text('Consultar'));
    await tester.pumpAndSettle();

    expect(find.text('Producto encontrado'), findsOneWidget);
    expect(find.text('Leche entera 1 L'), findsOneWidget);
    expect(find.textContaining('25.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
