import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const _sections = <Widget>[
    _DashboardTab(),
    _CashTab(),
    _InventoryTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('eShokAbarrotes', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('Tu negocio, bajo control', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: _sections[_selectedIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Caja'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventario'),
        ],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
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
              Text('VENTAS DE HOY', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1)),
              SizedBox(height: 8),
              Text('\$0.00', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Aún no hay ventas registradas', style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(child: _MetricCard(icon: Icons.receipt_long_outlined, title: 'Ventas', value: '0')),
            SizedBox(width: 12),
            Expanded(child: _MetricCard(icon: Icons.inventory_2_outlined, title: 'Productos', value: '0')),
          ],
        ),
        const SizedBox(height: 22),
        const Text('Accesos rápidos', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        _QuickAction(icon: Icons.add_shopping_cart_rounded, title: 'Nueva venta', subtitle: 'Cobrar productos del inventario'),
        _QuickAction(icon: Icons.playlist_add_rounded, title: 'Venta común', subtitle: 'Cobrar conceptos sin inventario'),
        _QuickAction(icon: Icons.add_box_outlined, title: 'Agregar producto', subtitle: 'Dar de alta mercancía'),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: const Color(0xFF6C4AB6)),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          Text(title, style: const TextStyle(color: Colors.black54)),
        ]),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFF0EAF9),
          foregroundColor: const Color(0xFF6C4AB6),
          child: Icon(icon),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () {},
      ),
    );
  }
}

class _CashTab extends StatelessWidget {
  const _CashTab();

  @override
  Widget build(BuildContext context) => const _EmptyModule(
    icon: Icons.point_of_sale_rounded,
    title: 'Caja',
    description: 'Aquí construiremos el punto de venta, el carrito, los pagos y los cortes de caja.',
  );
}

class _InventoryTab extends StatelessWidget {
  const _InventoryTab();

  @override
  Widget build(BuildContext context) => const _EmptyModule(
    icon: Icons.inventory_2_rounded,
    title: 'Inventario',
    description: 'Aquí administraremos productos, códigos de barras, existencias y movimientos.',
  );
}

class _EmptyModule extends StatelessWidget {
  const _EmptyModule({required this.icon, required this.title, required this.description});
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 36, backgroundColor: const Color(0xFFF0EAF9), foregroundColor: const Color(0xFF6C4AB6), child: Icon(icon, size: 34)),
          const SizedBox(height: 18),
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(description, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, height: 1.45)),
        ]),
      ),
    );
  }
}
