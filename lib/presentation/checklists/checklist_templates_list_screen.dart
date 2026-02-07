// lib/checklists/checklist_templates_list_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:inventario_app/models/checklist_models.dart';
import 'package:inventario_app/presentation/checklists/checklist_templates.dart';
import 'package:inventario_app/presentation/checklists/checklist_form_screen.dart';
import 'package:inventario_app/utils/equipo_icons.dart';

class ChecklistTemplatesListScreen extends StatefulWidget {
  const ChecklistTemplatesListScreen({super.key});

  @override
  State<ChecklistTemplatesListScreen> createState() =>
      _ChecklistTemplatesListScreenState();
}

class _ChecklistTemplatesListScreenState
    extends State<ChecklistTemplatesListScreen> {
  late Future<List<ChecklistTemplate>> _futureTemplates;

  /// Lista fija de tipos de vehículo
  static const List<String> _vehicleTypes = [
    'Sprinter',
    'Camioneta',
    'Retroexcavadora',
    'Camión Aljibe',
    'Camión Pluma',
    'Camión Tolva',
    'Camión 3/4 plano',
    'Camión 3/4 cerrado',
    'Grúa Telescópica',
    'Manlift',
    'Cama Baja',
    'Grúa sobre Camión',
    'Rampla',
    'Tracto Camión Pluma',
    'Tracto Camión',
    'Grúa Horquilla',
  ];

  @override
  void initState() {
    super.initState();
    _futureTemplates = loadAllChecklistTemplatesFromFirestore();
  }

  Future<void> _reload() async {
    setState(() {
      _futureTemplates = loadAllChecklistTemplatesFromFirestore();
    });
  }

  // ---------------------------------------------------------------------------
  // 🔥 Acción al tocar un tipo de vehículo
  // ---------------------------------------------------------------------------
  Future<void> _onTipoTap(
    BuildContext context,
    String tipo,
    List<ChecklistTemplate> templates,
  ) async {
    // 1) Buscar vehículos del tipo seleccionado
    final snapshot = await FirebaseFirestore.instance
        .collection('equipos')
        .where('tipo', isEqualTo: tipo)
        .orderBy('patente')
        .get();

    final equipos = snapshot.docs
        .map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'patente': (data['patente'] ?? '').toString(),
            'marca': (data['marca'] ?? '').toString(),
            'modelo': (data['modelo'] ?? '').toString(),
            'anio': (data['anio'] ?? '').toString(),
            'tipo': (data['tipo'] ?? '').toString(),
          };
        })
        .where((e) => e['patente']!.isNotEmpty)
        .toList();

    if (equipos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No hay vehículos registrados de tipo "$tipo".')),
      );
      return;
    }

    // 2) Mostrar selección de patente
    final patenteSeleccionada = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Seleccionar vehículo ($tipo)'),
          content: SizedBox(
            width: double.maxFinite,
            height: 350,
            child: ListView.builder(
              itemCount: equipos.length,
              itemBuilder: (_, index) {
                final eq = equipos[index];
                final patente = eq['patente']!;
                final titulo = "${eq['marca']} ${eq['modelo']}".trim();

                return Card(
                  child: ListTile(
                    leading: buildTipoIcon(tipo, size: 32),
                    title: Text(titulo.isEmpty ? patente : titulo),
                    subtitle: Text("Patente: $patente"),
                    onTap: () => Navigator.pop(dialogContext, patente),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, null),
              child: const Text("Cancelar"),
            ),
          ],
        );
      },
    );

    if (patenteSeleccionada == null) return;

    // ---------------------------------------------------------------------------
    // 🔥 VALIDAR QUE EL OPERADOR TENGA ASIGNADA ESA PATENTE
    // ---------------------------------------------------------------------------
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Usuario no autenticado.")),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

if (user == null || user.email == null) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text("No se pudo validar el usuario actual.")),
  );
  return;
}

// Buscar operador por correo
final operadorQuery = await FirebaseFirestore.instance
    .collection("operadores")
    .where("email", isEqualTo: user.email!.trim().toLowerCase())
    .limit(1)
    .get();


    if (operadorQuery.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No se pudo validar el operador.")),
      );
      return;
    }

    final operadorData = operadorQuery.docs.first.data();
    final List equiposAsignados =
        operadorData["equiposAsignados"] ?? const [];

    if (!equiposAsignados.contains(patenteSeleccionada)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "No tienes permiso para realizar checklist en el vehículo $patenteSeleccionada.",
          ),
        ),
      );
      return;
    }

    // ---------------------------------------------------------------------------
    // 3) Buscar la plantilla correspondiente
    // ---------------------------------------------------------------------------
    final matching = templates.where(
      (t) => t.tipo.trim().toLowerCase() == tipo.trim().toLowerCase(),
    );

    if (matching.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No existe checklist configurado para "$tipo".')),
      );
      return;
    }

    // ---------------------------------------------------------------------------
    // 4) ABRIR EL FORMULARIO (SI TIENE PERMISOS)
    // ---------------------------------------------------------------------------
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChecklistFormScreen(
          template: matching.first,
          vehiculo: patenteSeleccionada,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // UI PRINCIPAL
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo checklist'),
      ),
      body: FutureBuilder<List<ChecklistTemplate>>(
        future: _futureTemplates,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Error al cargar las plantillas'),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.redAccent,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final templates = snapshot.data ?? [];

          // 🟦 GRID DE TIPOS DE VEHÍCULO
          return RefreshIndicator(
            onRefresh: _reload,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;

                int crossAxisCount;
                double circleSize;

                if (width >= 1200) {
                  crossAxisCount = 6;
                  circleSize = 150;
                } else if (width >= 800) {
                  crossAxisCount = 4;
                  circleSize = 95;
                } else {
                  crossAxisCount = 3;
                  circleSize = 85;
                }

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 24),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _vehicleTypes.length,
                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  itemBuilder: (context, index) {
                    final tipo = _vehicleTypes[index];

                    return GestureDetector(
                      onTap: () => _onTipoTap(context, tipo, templates),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: circleSize,
                            height: circleSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 6,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            padding: const EdgeInsets.all(10),
                            child:
                                ClipOval(child: buildTipoIcon(tipo, size: 130)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tipo,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
