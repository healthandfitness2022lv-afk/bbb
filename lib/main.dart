import 'package:flutter/material.dart';
import 'package:inventario_app/app_routes.dart';
import 'package:inventario_app/utils/auth_gate.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'firebase_options.dart';
import 'package:inventario_app/theme/app_theme.dart'; // 👈 NUEVO

// 👇 Control global del modo oscuro (si quieres forzar o permitir toggle manual)
final ValueNotifier<bool> isDarkMode = ValueNotifier(false);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);

  // Firebase inicializado usando flutterfire
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, darkMode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Besalco Montajes',

          // 👇 Control de modo oscuro desde ValueNotifier
          themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,

          // 👇 Temas Corporativos
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,

          // 🌎 Localización
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('es'),
            Locale('en'),
          ],

          // 👇 Pantalla inicial
          home: const AuthGate(),

          // 👇 Rutas
          routes: AppRoutes.routes,
        );
      },
    );
  }
}
