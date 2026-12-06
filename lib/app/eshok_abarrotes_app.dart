import 'package:material_ui/material_ui.dart';

import 'app_router.dart';
import 'app_theme.dart';

class EShokAbarrotesApp extends StatelessWidget {
  const EShokAbarrotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'eShokAbarrotes',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}
