import 'package:material_ui/material_ui.dart';

/// Mantiene el contenido legible y centrado en teléfonos y pantallas amplias.
class AppContent extends StatelessWidget {
  const AppContent({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
