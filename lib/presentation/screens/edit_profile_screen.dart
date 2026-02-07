import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> data; // datos del operador

  const EditProfileScreen({super.key, required this.data});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController nombreCtrl;
  late TextEditingController telefonoCtrl;
  late TextEditingController especialidadCtrl;
  late TextEditingController cargoCtrl;
  late TextEditingController areaCtrl;
  late TextEditingController empresaCtrl;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    nombreCtrl = TextEditingController(text: widget.data["nombreCompleto"]);
    telefonoCtrl = TextEditingController(text: widget.data["telefono"]);
    especialidadCtrl = TextEditingController(text: widget.data["especialidad"]);
    cargoCtrl = TextEditingController(text: widget.data["cargo"]);
    areaCtrl = TextEditingController(text: widget.data["areaTrabajo"]);
    empresaCtrl = TextEditingController(text: widget.data["empresa"]);
  }

  @override
  void dispose() {
    nombreCtrl.dispose();
    telefonoCtrl.dispose();
    especialidadCtrl.dispose();
    cargoCtrl.dispose();
    areaCtrl.dispose();
    empresaCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (saving) return;

    setState(() => saving = true);

    final docId = widget.data["id"];
    final now = DateTime.now();

    await FirebaseFirestore.instance.collection("operadores").doc(docId).update({
      "nombreCompleto": nombreCtrl.text.trim(),
      "telefono": telefonoCtrl.text.trim(),
      "especialidad": especialidadCtrl.text.trim(),
      "cargo": cargoCtrl.text.trim(),
      "areaTrabajo": areaCtrl.text.trim(),
      "empresa": empresaCtrl.text.trim(),
      "updatedAt": now,
    });

    setState(() => saving = false);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Perfil actualizado correctamente")),
      );
    }
  }

  Widget _input(String label, TextEditingController ctrl,
      {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Editar perfil"),
      ),
      body: saving
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _input("Nombre completo", nombreCtrl),
                  _input("Teléfono", telefonoCtrl,
                      type: TextInputType.phone),
                  _input("Especialidad", especialidadCtrl),
                  _input("Cargo", cargoCtrl),
                  _input("Área de trabajo", areaCtrl),
                  _input("Empresa", empresaCtrl),

                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.save),
                      label: const Text("Guardar cambios"),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      onPressed: _saveChanges,
                    ),
                  )
                ],
              ),
            ),
    );
  }
}
