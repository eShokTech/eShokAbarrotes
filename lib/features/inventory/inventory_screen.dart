import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/app_content.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppContent(
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Color(0xFFF0EAF9),
                foregroundColor: Color(0xFF6C4AB6),
                child: Icon(Icons.inventory_2_rounded, size: 34),
              ),
              SizedBox(height: 18),
              Text(
                'Inventario',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 8),
              Text(
                'Aquí administraremos productos, códigos de barras, existencias y movimientos.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
