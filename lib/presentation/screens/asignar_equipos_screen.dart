import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:inventario_app/models/operador.dart';

class AsignarEquiposScreen extends StatefulWidget {
  final Operador operador;

  const AsignarEquiposScreen({super.key, required this.operador});

  @override
  State<AsignarEquiposScreen> createState() => _AsignarEquiposScreenState();
}

class _AsignarEquiposScreenState extends State<AsignarEquiposScreen> {
  String? _selectedTipo;
  List<String> _selectedPatentes = [];

  @override
  void initState() {
    super.initState();
    _cargarAsignacionesIniciales();
  }

  Future<void> _cargarAsignacionesIniciales() async {
    final doc = await FirebaseFirestore.instance
        .collection("operadores")
        .doc(widget.operador.id)
        .get();

    if (doc.exists) {
      final data = doc.data();
      setState(() {
        _selectedPatentes = List<String>.from(data?["equiposAsignados"] ?? []);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Asignar equipos a ${widget.operador.nombreCompleto}"),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),

          // ==========================================================
          // 🔹 TIPOS OBTENIDOS DIRECTO DESDE "equipos"
          // ==========================================================
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection("equipos").snapshots(),
              builder: (_, snap) {
                if (!snap.hasData) return const CircularProgressIndicator();

                // Obtener todos los tipos de los equipos existentes
                final tipos = snap.data!.docs
                    .map((d) => (d["tipo"] ?? "").toString())
                    .where((t) => t.isNotEmpty)
                    .toSet()
                    .toList();

                return DropdownButtonFormField<String>(
                  value: _selectedTipo,
                  decoration: const InputDecoration(
                    labelText: "Tipo de vehículo",
                    border: OutlineInputBorder(),
                  ),
                  items: tipos
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedTipo = v),
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          // ==========================================================
          // 🔹 LISTA DE VEHÍCULOS DEL TIPO SELECCIONADO
          // ==========================================================
          Expanded(
            child: _selectedTipo == null
                ? const Center(child: Text("Seleccione un tipo para ver los vehículos"))
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("equipos")
                        .where("tipo", isEqualTo: _selectedTipo)
                        .orderBy("patente")
                        .snapshots(),
                    builder: (_, snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final equipos = snap.data!.docs;

                      if (equipos.isEmpty) {
                        return const Center(
                          child: Text("No hay vehículos de este tipo."),
                        );
                      }

                      return ListView.builder(
                        itemCount: equipos.length,
                        itemBuilder: (_, i) {
                          final e = equipos[i];
final data = e.data() as Map<String, dynamic>;

final patente = data["patente"];
final marca = data["marca"] ?? "-";
final modelo = data["modelo"] ?? "-";
final tipo = data["tipo"] ?? "-";
final operativa = data["operativa"] == true;

return ListTile(
  leading: Icon(
    operativa ? Icons.check_circle : Icons.cancel,
    color: operativa ? Colors.green : Colors.red,
    size: 28,
  ),
  title: Text(patente ?? "SIN PATENTE"),
  subtitle: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text("Marca: $marca"),
      Text("Modelo: $modelo"),
      Text("Tipo: $tipo"),
    ],
  ),
  trailing: Checkbox(
    value: _selectedPatentes.contains(patente),
    onChanged: (checked) {
      if (patente == null) return;
      setState(() {
        if (checked == true) {
          _selectedPatentes.add(patente);
        } else {
          _selectedPatentes.remove(patente);
        }
      });
    },
  ),
  onTap: () {
    if (patente == null) return;
    setState(() {
      if (_selectedPatentes.contains(patente)) {
        _selectedPatentes.remove(patente);
      } else {
        _selectedPatentes.add(patente);
      }
    });
  },
);

                        },
                      );
                    },
                  ),
          ),
        ],
      ),

      // ==========================================================
      // 🔹 GUARDAR ASIGNACIONES
      // ==========================================================
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.save),
        label: const Text("Guardar asignación"),
        onPressed: _guardarAsignacion,
      ),
    );
  }

  Future<void> _guardarAsignacion() async {
    await FirebaseFirestore.instance
        .collection("operadores")
        .doc(widget.operador.id)
        .update({
      "equiposAsignados": _selectedPatentes,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Asignaciones guardadas")),
    );

    Navigator.pop(context);
  }
}
