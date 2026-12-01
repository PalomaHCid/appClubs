import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/storage/token_storage.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/club_repository.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/clubs_provider.dart';

void main() {
  runApp(const MyApp());
}

/// Registra repositorios y providers una sola vez para toda la app.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Conexión con la API (ver lib/core/config/.env.dart).
        Provider(create: (_) => TokenStorage()),
        Provider(
          create: (context) =>
              ApiClient(tokenProvider: context.read<TokenStorage>().read),
          dispose: (_, api) => api.dispose(),
        ),

        // Repositorios (capa de datos).
        Provider(
          create: (context) => AuthRepository(
            api: context.read<ApiClient>(),
            tokenStorage: context.read<TokenStorage>(),
          ),
        ),
        Provider(
          create: (context) => ClubRepository(context.read<ApiClient>()),
        ),

        // Estado de la app.
        ChangeNotifierProvider(
          create: (context) => AuthProvider(
            context.read<AuthRepository>(),
            unauthorizedEvents: context.read<ApiClient>().unauthorizedEvents,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ClubsProvider>(
          create: (context) => ClubsProvider(context.read<ClubRepository>()),
          update: (_, auth, clubs) => clubs!..updateUser(auth.uid),
        ),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router = createAppRouter(context.read<AuthProvider>());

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
