import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/storage/token_storage.dart';
import 'core/storage/preferences_storage.dart';
import 'presentation/providers/preferences_provider.dart';
import 'presentation/providers/reminders_provider.dart';

import 'data/repositories/auth_repository.dart';
import 'data/repositories/club_repository.dart';
import 'data/repositories/postulaciones_repository.dart';

import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/clubs_provider.dart';
import 'presentation/providers/my_clubs_provider.dart';

void main() {
  runApp(const MyApp());
}

/// Registra repositorios y providers una sola vez
/// para toda la aplicación.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ==================================================
        // CONEXIÓN CON LA API
        // ==================================================

        Provider(
          create: (_) => TokenStorage(),
        ),

        Provider(
          create: (context) => ApiClient(
            tokenProvider:
                context.read<TokenStorage>().read,
          ),
          dispose: (_, api) => api.dispose(),
        ),

        // ==================================================
        // REPOSITORIOS
        // ==================================================

        Provider(
          create: (context) => AuthRepository(
            api: context.read<ApiClient>(),
            tokenStorage:
                context.read<TokenStorage>(),
          ),
        ),

        Provider(
          create: (context) => ClubRepository(
            context.read<ApiClient>(),
          ),
        ),

        Provider(
          create: (context) => PostulacionesRepository(context.read<ApiClient>()),
        ),

        // ==================================================
        // AUTENTICACIÓN
        // ==================================================

        ChangeNotifierProvider(
          create: (context) => AuthProvider(
            context.read<AuthRepository>(),
            unauthorizedEvents:
                context.read<ApiClient>()
                    .unauthorizedEvents,
          ),
        ),

        // ==================================================
        // CATÁLOGO GENERAL DE CLUBES
        // ==================================================

        ChangeNotifierProxyProvider<AuthProvider, RemindersProvider>(
          lazy: false,
          create: (_) => RemindersProvider(),
          update: (_, auth, reminders) =>
              reminders!..updateUser(auth.uid, ready: auth.status != AuthStatus.unknown),
        ),

        ChangeNotifierProxyProvider<AuthProvider, PreferencesProvider>(
          create: (_) => PreferencesProvider(PreferencesStorage()),
          update: (_, auth, prefs) => prefs!..updateUser(auth.uid),
        ),

        ChangeNotifierProxyProvider<
            AuthProvider, ClubsProvider>(
          create: (context) => ClubsProvider(
            context.read<ClubRepository>(),
          ),

          update: (_, auth, clubs) =>
              clubs!..updateUser(auth.uid),
        ),

        // ==================================================
        // MIS CLUBES — NUEVO PROVIDER
        // Solo consulta inscripciones de estudiantes.
        // ==================================================

        ChangeNotifierProxyProvider<
            AuthProvider, MyClubsProvider>(
          lazy: false,

          create: (context) => MyClubsProvider(
            context.read<ClubRepository>(),
          ),

          update: (_, auth, myClubs) =>
              myClubs!
                ..updateUser(
                  auth.uid,
                  isStudent:
                      auth.profile?.isStudent ?? false,
                ),
        ),
      ],

      child: const _AppView(),
    );
  }
}

// ============================================================
// CONFIGURACIÓN GENERAL DE LA APLICACIÓN
// ============================================================

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() =>
      _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router =
      createAppRouter(
        context.read<AuthProvider>(),
      );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Hub de Clubes ESCOM',

      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
      ),

      routerConfig: _router,
    );
  }
}
