import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/app_database.dart';
import '../../../data/local/app_database_provider.dart';
import '../data/user_repository.dart';
import '../domain/auth_policy.dart';
final userRepositoryProvider = Provider<UserRepository>((ref)=>UserRepository(ref.watch(appDatabaseProvider)));
class AuthSession extends ChangeNotifier {
 String? userId,displayName; UserRole? role;
 bool get isAuthenticated=>userId!=null&&role!=null;
 void signIn(AppUser user){userId=user.id;displayName=user.displayName;role=UserRole.fromStorage(user.role);notifyListeners();}
 void signOut(){userId=null;displayName=null;role=null;notifyListeners();}
 bool can(AppPermission permission)=>role!=null&&hasPermission(role!,permission);
}
final authSessionProvider = ChangeNotifierProvider<AuthSession>((ref)=>AuthSession());
