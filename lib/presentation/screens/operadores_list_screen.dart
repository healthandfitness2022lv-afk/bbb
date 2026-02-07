import 'package:flutter/material.dart';
import 'package:inventario_app/managers/operadores_manager.dart';
import 'package:inventario_app/models/operador.dart';

import 'nuevo_operador_screen.dart';
import 'asignar_equipos_screen.dart';

class OperadoresListScreen extends StatelessWidget {
  const OperadoresListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = OperadoresManager();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Operadores"),
      ),
      body: StreamBuilder<List<Operador>>(
        stream: manager.watchOperadores(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final operadores = snapshot.data!;

          if (operadores.isEmpty) {
            return const Center(
              child: Text("No hay operadores registrados."),
            );
          }

          return ListView.builder(
            itemCount: operadores.length,
            itemBuilder: (context, i) {
              final op = operadores[i];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),

                child: InkWell(
                  onLongPress: () => _mostrarMenuOpciones(context, op),

                  child: ExpansionTile(
                    leading: CircleAvatar(
                      child: Text(op.nombreCompleto[0].toUpperCase()),
                    ),

                    title: Text(op.nombreCompleto),

                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("RUT: ${op.rut}"),
                        Text("Cargo: ${op.cargo}"),
                        Text("Área: ${op.areaTrabajo}"),
                        Text("Empresa: ${op.empresa}"),
                        const SizedBox(height: 6),
                        Text(
                          "${op.equiposAsignados.length} equipos asignados",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blueAccent),
                        ),
                      ],
                    ),

                    children: [
                      if (op.equiposAsignados.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text("No tiene equipos asignados."),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(
                              left: 16, right: 16, bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: op.equiposAsignados.map((patente) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.directions_car, size: 18),
                                    const SizedBox(width: 6),
                                    Text(patente),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const NuevoOperadorScreen(),
            ),
          );
        },
        label: const Text("Nuevo operador"),
        icon: const Icon(Icons.add),
      ),
    );
  }

  // ===============================================================
  // 🔥 MENÚ DE OPCIONES
  // ===============================================================
  void _mostrarMenuOpciones(BuildContext context, Operador op) {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text("Editar operador"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NuevoOperadorScreen(operador: op),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.directions_car),
              title: const Text("Asignar equipos"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AsignarEquiposScreen(operador: op),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
