import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:inventario_app/services/cloudinary_service.dart';
import 'package:inventario_app/presentation/screens/edit_profile_screen.dart';
import 'package:inventario_app/utils/equipo_icons.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? operadorData;
  bool loading = true;
  List<Map<String, dynamic>> vehiculosDetallados = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final auth = FirebaseAuth.instance.currentUser;
    if (auth == null) return;

    final snap = await FirebaseFirestore.instance
        .collection("operadores")
        .where("email", isEqualTo: auth.email)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return;

    operadorData = snap.docs.first.data();
    final List asignados = operadorData!["equiposAsignados"] ?? [];

    vehiculosDetallados = [];

    for (final patente in asignados) {
      final vSnap = await FirebaseFirestore.instance
          .collection("equipos")
          .where("patente", isEqualTo: patente)
          .limit(1)
          .get();

      if (vSnap.docs.isNotEmpty) {
        vehiculosDetallados.add(vSnap.docs.first.data());
      }
    }

    setState(() => loading = false);
  }

  Future<void> _uploadProfilePhoto() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img == null) return;

    final bytes = await img.readAsBytes();
    final url = await CloudinaryService.uploadProfilePhoto(bytes);
    if (url == null) return;

    final auth = FirebaseAuth.instance.currentUser;
    if (auth == null) return;

    final snap = await FirebaseFirestore.instance
        .collection("operadores")
        .where("email", isEqualTo: auth.email)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return;

    final docId = snap.docs.first.id;

    await FirebaseFirestore.instance
        .collection("operadores")
        .doc(docId)
        .update({"fotoPerfil": url});

    setState(() {
      operadorData!["fotoPerfil"] = url;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Foto de perfil actualizada")),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: const Text("Mi perfil")),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final foto = operadorData!["fotoPerfil"];

    return Scaffold(
  appBar: AppBar(
    elevation: 0,
    backgroundColor: Colors.white,
    foregroundColor: Colors.black87,
    title: const Text(
      "Mi perfil",
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Image.asset(
          'assets/images/bonatti_logo.jpeg',
          height: 34,
        ),
      ),
    ],
  ),

  body: SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        const SizedBox(height: 10),

        // =======================================================
        //      FOTO DE PERFIL + DATOS AL MISMO NIVEL
        // =======================================================
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FOTO
            GestureDetector(
              onTap: _uploadProfilePhoto,
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey[300],
                backgroundImage: foto != null && foto.toString().isNotEmpty
                    ? NetworkImage(foto)
                    : null,
                child: foto == null
                    ? const Icon(Icons.camera_alt, size: 40)
                    : null,
              ),
            ),

            const SizedBox(width: 20),

            // DATOS PERSONALES
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    operadorData!["nombreCompleto"] ?? "",
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    "${operadorData!["cargo"] ?? ""} • ${operadorData!["areaTrabajo"] ?? ""}",
                    style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                  ),

                  Text(
                    operadorData!["empresa"] ?? "",
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),

                  const SizedBox(height: 14),

                  _infoRow("Correo", operadorData!["email"]),
                  _infoRow("Teléfono", operadorData!["telefono"]),
                  _infoRow("Especialidad",
                      operadorData!["especialidad"] ?? "-"),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 25),

        // =======================================================
        //           VEHÍCULOS ASIGNADOS (cards modernas)
        // =======================================================
        _buildVehiculosAsignados(),

        const SizedBox(height: 20),

        // =======================================================
        //           BOTÓN EDITAR PERFIL
        // =======================================================
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.edit, size: 18),
            label: const Text("Editar mis datos"),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(data: operadorData!),
                ),
              );
            },
          ),
        ),
      ],
    ),
  ),
);

  }

  // ===========================================
  //   W I D G E T S   D E   S E C C I Ó N
  // ===========================================

  Widget _buildVehiculosAsignados() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Vehículos asignados",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),

          if (vehiculosDetallados.isEmpty)
            const Text("No tienes vehículos asignados"),

          if (vehiculosDetallados.isNotEmpty)
            ...vehiculosDetallados.map((v) {
              final patente = v["patente"] ?? "-";
              final marca = v["marca"] ?? "-";
              final modelo = v["modelo"] ?? "-";
              final tipo = v["tipo"] ?? "Vehículo";

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 5,
                      offset: const Offset(0, 3),
                    )
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 12),

                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 52,
                      height: 52,
                      color: Colors.grey[200],
                      child: buildTipoIcon(
                        tipo,
                        size: 46,
                      ),
                    ),
                  ),

                  title: Text(
                    "$marca $modelo",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Patente: $patente",
                          style: TextStyle(
                              color: Colors.grey[700], fontSize: 14)),
                      Text(tipo,
                          style: TextStyle(
                              color: Colors.blueGrey.shade600,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              "$label:",
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value ?? "-",
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
