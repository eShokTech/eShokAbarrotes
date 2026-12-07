import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_manager_contracts.dart';

/// Null hasta que exista un transporte remoto real. No simula conectividad.
final appManagerGatewayProvider = Provider<AppManagerGateway?>((ref) => null);
