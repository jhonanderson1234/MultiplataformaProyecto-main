import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/inventario_provider.dart';
import 'presentation/providers/theme_provider.dart'; // Importación agregada
import 'router/app_router.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_strings.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ChinaBusinessApp());
}

class ChinaBusinessApp extends StatelessWidget {
  const ChinaBusinessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()), // Agregado
        ChangeNotifierProvider(
          create: (_) => AuthProvider()..inicializarParaPruebas(),
        ),
        ChangeNotifierProvider(
          create: (_) => InventarioProvider(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp.router(
            title: AppStrings.appNombre,
            debugShowCheckedModeBanner: false,
            themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,

            // CONFIGURACIÓN DEL MODO CLARO (Luz)
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF2F3F7), // Fondo gris claro de tus pantallas
              cardColor: Colors.white,
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.rojo,
                brightness: Brightness.light,
              ),
            ),

            // CONFIGURACIÓN DEL MODO OSCURO (Noche - Aplica a TODAS las pantallas)
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF121212), // Fuerza a que Mermas y todo sea oscuro
              cardColor: const Color(0xFF1E1E1E),               // Tarjetas oscuras globales
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.rojo,
                brightness: Brightness.dark,
                surface: const Color(0xFF1E1E1E),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: AppColors.rojo,
                foregroundColor: Colors.white,
              ),
            ),
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}