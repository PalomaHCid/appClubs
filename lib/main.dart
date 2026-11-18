import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'data/repositories/application_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/club_repository.dart';
import 'data/repositories/in_memory/in_memory_application_repository.dart';
import 'data/repositories/in_memory/in_memory_auth_repository.dart';
import 'data/repositories/in_memory/in_memory_club_repository.dart';
import 'presentation/providers/applications_provider.dart';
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
        // Repositorios (capa de datos). Por ahora son implementaciones en
        // memoria; al conectar Supabase solo se cambian estas tres líneas.
        Provider<AuthRepository>(create: (_) => InMemoryAuthRepository()),
        Provider<ClubRepository>(create: (_) => InMemoryClubRepository()),
        Provider<ApplicationRepository>(
          create: (_) => InMemoryApplicationRepository(),
        ),

        // Estado de la app.
        ChangeNotifierProvider(
          create: (context) => AuthProvider(context.read<AuthRepository>()),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ClubsProvider>(
          create: (context) => ClubsProvider(context.read<ClubRepository>()),
          update: (_, auth, clubs) => clubs!..updateUser(auth.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ApplicationsProvider>(
          create: (context) =>
              ApplicationsProvider(context.read<ApplicationRepository>()),
          update: (_, auth, applications) =>
              applications!..updateUser(auth.uid),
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
