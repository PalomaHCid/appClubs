import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/providers/auth_provider.dart';
import '../../presentation/auth/password_reset_args.dart';
import '../../presentation/auth/screens/login_screen.dart';
import '../../presentation/auth/screens/new_password_screen.dart';
import '../../presentation/auth/screens/recovery_screen.dart';
import '../../presentation/auth/screens/register_screen.dart';
import '../../presentation/auth/screens/verify_code_screen.dart';
import '../../presentation/clubs/screens/club_catalog_screen.dart';
import '../../presentation/clubs/screens/club_detail_screen.dart';
import '../../presentation/profile/screens/profile_screen.dart';

/// Rutas de la aplicación.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String recovery = '/recovery';
  static const String recoveryCode = '/recovery/code';
  static const String recoveryNewPassword = '/recovery/new-password';
  static const String catalog = '/';
  static const String profile = '/profile';

  static String clubDetail(String clubId) => '/clubs/$clubId';

  /// Rutas a las que se puede entrar sin sesión.
  static const Set<String> publicRoutes = {
    login,
    register,
    recovery,
    recoveryCode,
    recoveryNewPassword,
  };
}

/// Crea el router. Se vuelve a evaluar el `redirect` cada vez que
/// [AuthProvider] notifica un cambio (inicio o cierre de sesión).
GoRouter createAppRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: AppRoutes.catalog,
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isPublic = AppRoutes.publicRoutes.contains(location);

      switch (auth.status) {
        case AuthStatus.unknown:
          return location == AppRoutes.splash ? null : AppRoutes.splash;
        case AuthStatus.unauthenticated:
          return isPublic ? null : AppRoutes.login;
        case AuthStatus.authenticated:
          return isPublic || location == AppRoutes.splash
              ? AppRoutes.catalog
              : null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.recovery,
        builder: (context, state) => const RecoveryScreen(),
      ),
      // Los pasos 2 y 3 reciben el correo (y el código) por `extra`; si no
      // llega (p. ej. al recargar en web), se regresa al inicio del flujo.
      GoRoute(
        path: AppRoutes.recoveryCode,
        redirect: (context, state) =>
            state.extra is PasswordResetArgs ? null : AppRoutes.recovery,
        builder: (context, state) => VerifyCodeScreen(
          email: (state.extra! as PasswordResetArgs).email,
        ),
      ),
      GoRoute(
        path: AppRoutes.recoveryNewPassword,
        redirect: (context, state) {
          final args = state.extra;
          return args is PasswordResetArgs && args.code != null
              ? null
              : AppRoutes.recovery;
        },
        builder: (context, state) {
          final args = state.extra! as PasswordResetArgs;
          return NewPasswordScreen(email: args.email, code: args.code!);
        },
      ),
      GoRoute(
        path: AppRoutes.catalog,
        builder: (context, state) => const ClubCatalogScreen(),
      ),
      GoRoute(
        path: '/clubs/:clubId',
        builder: (context, state) => ClubDetailScreen(
          clubId: state.pathParameters['clubId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
}
