import 'package:flutter_test/flutter_test.dart';
import 'package:eshok_abarrotes/app/eshok_abarrotes_app.dart';

void main() {
  testWidgets('muestra el inicio y la navegación principal', (tester) async {
    await tester.pumpWidget(const EShokAbarrotesApp());

    expect(find.text('eShokAbarrotes'), findsOneWidget);
    expect(find.text('Tu negocio, bajo control'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Caja'), findsOneWidget);
    expect(find.text('Inventario'), findsOneWidget);
  });
}
