import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/app_content.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        AppContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: 'Ventas de hoy: cero pesos',
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C4AB6), Color(0xFF9273CE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VENTAS DE HOY',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        r'$0.00',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Aún no hay ventas registradas',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.receipt_long_outlined,
                      title: 'Ventas',
                      value: '0',
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.inventory_2_outlined,
                      title: 'Productos',
                      value: '0',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Accesos rápidos',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const _QuickAction(
                icon: Icons.add_shopping_cart_rounded,
                title: 'Nueva venta',
                subtitle: 'Cobrar productos del inventario',
              ),
              const _QuickAction(
                icon: Icons.playlist_add_rounded,
                title: 'Venta común',
                subtitle: 'Cobrar conceptos sin inventario',
              ),
              _QuickAction(
                icon: Icons.add_box_outlined,
                title: 'Agregar producto',
                subtitle: 'Dar de alta mercancía',
                onTap: () => context.push('/inventario/producto/nuevo'),
              ),
              _QuickAction(
                icon: Icons.qr_code_scanner,
                title: 'Escanear producto',
                subtitle: 'Buscar mercancía por código de barras',
                onTap: () => context.push('/inventario/escaner'),
              ),
              _QuickAction(
                icon: Icons.price_check_outlined,
                title: 'Checador de precios',
                subtitle: 'Consultar el precio de un producto',
                onTap: () => context.push('/inventario/precios'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF6C4AB6)),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(title, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Semantics(
        button: true,
        label: '$title. $subtitle',
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFF0EAF9),
            foregroundColor: const Color(0xFF6C4AB6),
            child: Icon(icon),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      ),
    );
  }
}
