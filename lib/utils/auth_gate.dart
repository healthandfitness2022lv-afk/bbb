import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:inventario_app/presentation/screens/home_screen.dart';
import 'package:inventario_app/presentation/screens/login_screen.dart';
import 'package:inventario_app/utils/current_user.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  /// Solo permitimos estos 3 roles “nuevos”
  static const Set<String> _allowedRoles = {
    'administrador',
    'supervisor',
    'operador',
  };

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginScreen();
        }

        final user = snapshot.data!;
        // Debug
        // ignore: avoid_print
        print('AuthGate: uid=${user.uid}, email=${user.email}');

        return FutureBuilder<Map<String, dynamic>>(
          future: _loadOrCreateUserDoc(user),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (userSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Text(
                    'Error cargando datos del usuario:\n${userSnapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            if (!userSnapshot.hasData) {
              return const Scaffold(
                body: Center(
                  child: Text("No se pudieron obtener los datos del usuario."),
                ),
              );
            }

            final data = userSnapshot.data!;

            // Rol crudo desde Firestore
            final rawRole = (data['role'] ?? '').toString();
            String role = rawRole.toLowerCase().trim();

            // Compatibilidad hacia atrás con nombres antiguos
            switch (role) {
              case 'admin':
                role = 'administrador';
                break;
              case 'bodeguero':
                role = 'operador';
                break;
            }

            if (role.isEmpty) {
              return const Scaffold(
                body: Center(
                  child: Text("Esperando asignación de rol..."),
                ),
              );
            }

            if (!_allowedRoles.contains(role)) {
              return Scaffold(
                body: Center(
                  child: Text(
                    "Rol no permitido: $rawRole\nContacta a un administrador.",
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            // Nombre: soportar 'nombre', 'Nombre' y 'name'
            final nombre =
                (data['nombre'] ?? data['Nombre'] ?? data['name'] ?? '')
                    .toString()
                    .trim();

            final bodega = (data['bodega'] ?? '').toString().trim();

            // Guardar datos globales del usuario
            final currentUser = CurrentUser();
            currentUser.uid = user.uid;
            currentUser.role = role; // administrador / supervisor / operador
            currentUser.name = nombre.isEmpty
                ? (user.displayName ?? user.email ?? 'Usuario')
                : nombre;
            currentUser.bodega = bodega;
            currentUser.email = user.email;

            // Cargar datos según permisos (aunque sea vacío por ahora)
            return FutureBuilder(
              future: _loadDataConPermisos(role: role),
              builder: (context, s) {
                if (s.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                return const HomeScreen();
              },
            );
          },
        );
      },
    );
  }

  /// Carga el doc de `users/{uid}` y lo crea si no existe.
  Future<Map<String, dynamic>> _loadOrCreateUserDoc(User user) async {
    final docRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    final snap = await docRef.get();

    if (!snap.exists) {
      final now = DateTime.now();

      final defaultData = <String, dynamic>{
        'nombre': user.displayName ?? 'Usuario',
        'email': user.email ?? '',
        'role': 'administrador', // rol por defecto si no existe doc
        'createdAt': Timestamp.fromDate(now),
        // 'bodega': 'Principal', // si quieres setear una por defecto
      };

      await docRef.set(defaultData);

      return defaultData;
    }

    final data = snap.data();
    if (data == null) {
      throw 'Documento de usuario vacío en "users/${user.uid}"';
    }

    return data;
  }

  /// Aquí puedes cargar datos iniciales según el rol (inventario, checklist, etc.).
  Future<void> _loadDataConPermisos({required String role}) async {
    // if (role == 'administrador') {
    //   await SomeManager().loadAll();
    // } else if (role == 'operador') {
    //   await ChecklistManager().loadTemplatesBasicos();
    // }
    return;
  }
}
