import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'data/repositories/application_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/club_repository.dart';
import 'firebase_options.dart';
import 'presentation/applications/providers/applications_provider.dart';
import 'presentation/auth/providers/auth_provider.dart';
import 'presentation/clubs/providers/clubs_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

/// Registra repositorios y providers una sola vez para toda la app.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Repositorios (capa de datos).
        Provider(create: (_) => AuthRepository()),
        Provider(create: (_) => ClubRepository()),
        Provider(create: (_) => ApplicationRepository()),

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
