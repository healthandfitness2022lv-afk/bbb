import 'package:flutter/material.dart';
import 'package:inventario_app/presentation/screens/login_screen.dart';
import 'package:inventario_app/presentation/screens/home_screen.dart';
import 'package:inventario_app/presentation/screens/equipos_list_screen.dart';
import 'package:inventario_app/presentation/screens/nuevo_equipo_screen.dart';
import 'package:inventario_app/presentation/screens/operadores_list_screen.dart';
import 'package:inventario_app/presentation/checklists/checklists_del_dia_screen.dart';

class AppRoutes {
  static const String login = "/login";
  static const String home = "/home";
  static const String equipos = "/equipos";
  static const String nuevoEquipo = "/nuevoEquipo";
  static const String misEquipos = "/misEquipos";
  static const String operadores = "/operadores";
  static const String checklistsDia = "/panel/checklistsDia";
  static Map<String, Widget Function(BuildContext)> routes = {
    login: (context) => const LoginScreen(),
    home: (context) => const HomeScreen(),
    equipos: (context) => const EquiposListScreen(),
    nuevoEquipo: (context) => const NuevoEquipoScreen(),
    operadores: (context) => const OperadoresListScreen(),
    checklistsDia: (context) => const ChecklistsDelDiaScreen(),
  };
}
