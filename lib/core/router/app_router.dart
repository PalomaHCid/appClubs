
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
import '../../presentation/clubs/screens/my_clubs_screen.dart';
import '../../presentation/clubs/screens/my_postulaciones_screen.dart';

import '../../presentation/profile/screens/profile_screen.dart';
import '../../presentation/management/admin_screen.dart';
import '../../presentation/management/manager_screen.dart';

// ============================================================
// CLUBHUB — CAMPUS EDITION
// Rutas de la aplicación.
// ============================================================

abstract final class AppRoutes {
  static const String splash = '/splash';

  static const String login = '/login';

  static const String register = '/register';

  static const String recovery = '/recovery';

  static const String recoveryCode = '/recovery/code';

  static const String recoveryNewPassword =
      '/recovery/new-password';

  static const String catalog = '/';

  static const String profile = '/profile';
  static const String admin = '/admin';
  static const String manager = '/manager';

  // Nueva ruta exclusiva para estudiantes.
  static const String myClubs = '/my-clubs';
  static const String myPostulaciones = '/my-postulaciones';

  static String clubDetail(String clubId) =>
      '/clubs/$clubId';

  /// Rutas disponibles sin iniciar sesión.
  static const Set<String> publicRoutes = {
    login,
    register,
    recovery,
    recoveryCode,
    recoveryNewPassword,
  };

  /// Rutas exclusivas para estudiantes.
  static const Set<String> studentRoutes = {
    myClubs,
    myPostulaciones,
  };
}

// ============================================================
// CONFIGURACIÓN DEL ROUTER
// ============================================================

GoRouter createAppRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: AppRoutes.catalog,

    refreshListenable: auth,

    // ========================================================
    // AUTENTICACIÓN Y CONTROL DE ACCESO
    // ========================================================

    redirect: (context, state) {
      final location = state.matchedLocation;

      final isPublic =
          AppRoutes.publicRoutes.contains(location);

      switch (auth.status) {
        case AuthStatus.unknown:
          return location == AppRoutes.splash
              ? null
              : AppRoutes.splash;

        case AuthStatus.unauthenticated:
          return isPublic
              ? null
              : AppRoutes.login;

        case AuthStatus.authenticated:
          // Evita regresar al login con sesión activa.
          if (isPublic ||
              location == AppRoutes.splash) {
            return AppRoutes.catalog;
          }

          // Restringe las rutas exclusivas de estudiantes.
          final isStudent =
              auth.profile?.isStudent ?? false;

          if (AppRoutes.studentRoutes.contains(location) &&
              !isStudent) {
            return AppRoutes.catalog;
          }

          if (location == AppRoutes.admin && !(auth.profile?.isAdmin ?? false)) return AppRoutes.catalog;
          if (location == AppRoutes.manager && !(auth.profile?.isClubManager ?? false)) return AppRoutes.catalog;
          return null;
      }
    },

    routes: [
      // ======================================================
      // PANTALLA DE CARGA INICIAL
      // ======================================================

      GoRoute(
        path: AppRoutes.splash,

        builder: (context, state) => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),

      // ======================================================
      // AUTENTICACIÓN
      // ======================================================

      GoRoute(
        path: AppRoutes.login,

        builder: (context, state) =>
            const LoginScreen(),
      ),

      GoRoute(
        path: AppRoutes.register,

        builder: (context, state) =>
            const RegisterScreen(),
      ),

      // ======================================================
      // RECUPERACIÓN DE CONTRASEÑA
      // ======================================================

      GoRoute(
        path: AppRoutes.recovery,

        builder: (context, state) =>
            const RecoveryScreen(),
      ),

      GoRoute(
        path: AppRoutes.recoveryCode,

        redirect: (context, state) =>
            state.extra is PasswordResetArgs
                ? null
                : AppRoutes.recovery,

        builder: (context, state) =>
            VerifyCodeScreen(
          email: (state.extra! as PasswordResetArgs)
              .email,
        ),
      ),

      GoRoute(
        path: AppRoutes.recoveryNewPassword,

        redirect: (context, state) {
          final args = state.extra;

          return args is PasswordResetArgs &&
                  args.code != null
              ? null
              : AppRoutes.recovery;
        },

        builder: (context, state) {
          final args =
              state.extra! as PasswordResetArgs;

          return NewPasswordScreen(
            email: args.email,
            code: args.code!,
          );
        },
      ),

      // ======================================================
      // HOME Y CATÁLOGO
      // ======================================================

      GoRoute(
        path: AppRoutes.catalog,

        builder: (context, state) =>
            const ClubCatalogScreen(),
      ),

      // ======================================================
      // DETALLES DEL CLUB
      // ======================================================

      GoRoute(
        path: '/clubs/:clubId',

        builder: (context, state) =>
            ClubDetailScreen(
          clubId: state.pathParameters['clubId']!,
        ),
      ),

      // ======================================================
      // MIS CLUBES — SOLO ESTUDIANTES
      // ======================================================

      GoRoute(
        path: AppRoutes.myClubs,

        builder: (context, state) =>
            const MyClubsScreen(),
      ),

      GoRoute(
        path: AppRoutes.myPostulaciones,
        builder: (context, state) => MyPostulacionesScreen(key: ValueKey(auth.uid)),
      ),

      // ======================================================
      // PERFIL DE USUARIO
      // ======================================================

      GoRoute(path: AppRoutes.admin, builder: (context, state) => AdminScreen(key: ValueKey(auth.uid))),
      GoRoute(path: AppRoutes.manager, builder: (context, state) => ManagerScreen(key: ValueKey(auth.uid))),
      GoRoute(
        path: AppRoutes.profile,

        builder: (context, state) =>
            const ProfileScreen(),
      ),
    ],
  );
}
