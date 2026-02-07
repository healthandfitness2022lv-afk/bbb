import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:signature/signature.dart';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:inventario_app/models/checklist_models.dart';
import 'package:inventario_app/services/cloudinary_service.dart';
import 'package:inventario_app/utils/checklist_pdf_utils.dart';
import 'package:inventario_app/utils/signature_utils.dart';
import 'package:inventario_app/services/user_service.dart';



class ChecklistReviewScreen extends StatefulWidget {
  final String checklistId;

  const ChecklistReviewScreen({
    super.key,
    required this.checklistId,
  });

  @override
  State<ChecklistReviewScreen> createState() => _ChecklistReviewScreenState();
}

class _ChecklistReviewScreenState extends State<ChecklistReviewScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _loadingPdf = true;
  String? _supervisorNombre;
String? _supervisorRut;
String? _savedSignatureUrl;
bool _useSavedSignature = false;



  Map<String, dynamic>? _data;
  Uint8List? _pdfPreviewBytes;
  String? _currentUserRole;

  final SignatureController _supervisorSign = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.transparent,
  );

  @override
  void initState() {
    super.initState();
    _loadChecklist();
    _loadUserRole();
    _loadSavedSignature(); // 👈 NUEVO

  }


  Future<void> _loadSavedSignature() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;

  final snap = await FirebaseFirestore.instance
      .collection("users")
      .doc(uid)
      .get();

  final url = snap.data()?["signature"]?["url"];

  if (url != null && url.toString().isNotEmpty) {
    setState(() {
      _savedSignatureUrl = url.toString();
    });
  }
}


  // ============================================================
  // Cargar rol del usuario
  // ============================================================
  Future<void> _loadUserRole() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;

  final snap =
      await FirebaseFirestore.instance.collection("users").doc(uid).get();

  final data = snap.data() ?? {};

  _currentUserRole = (data["role"] ?? "").toString();

  // 👇 estos 2 son los que faltaban
  _supervisorNombre = (data["nombre"] ?? data["Nombre"] ?? "Supervisor").toString();
  _supervisorRut = (data["rut"] ?? "").toString();

  setState(() {});
}


  // ============================================================
  // Cargar checklist
  // ============================================================
  Future<void> _loadChecklist() async {
    final ref = FirebaseFirestore.instance
        .collection("checklists")
        .doc(widget.checklistId);

    final snap = await ref.get();

    if (!snap.exists) {
      setState(() {
        _data = null;
        _loading = false;
      });
      return;
    }

    final d = snap.data()!;

    _data = {
      ...d,
      "answers": Map<String, dynamic>.from(d["answers"] ?? {}),
      "observations": Map<String, dynamic>.from(d["observations"] ?? {}),
      "textualAnswers": Map<String, dynamic>.from(d["textualAnswers"] ?? {}),
      "damagePoints": Map<String, dynamic>.from(d["damagePoints"] ?? {}),
    };

    await _generatePdfPreview();

    setState(() => _loading = false);
  }


  // ============================================================
  // Generar PDF preview (USA TU ChecklistPdfUtils)
  // ============================================================
  Future<void> _generatePdfPreview() async {
    setState(() => _loadingPdf = true);

    final templateSnap = await FirebaseFirestore.instance
        .collection("checklist_templates")
        .doc(_data!["templateId"])
        .get();

    final template = ChecklistTemplate.fromMap(
      templateSnap.id,
      templateSnap.data()!,
    );
    template.normalizeQuestionIds();

    final pdfBytes = await ChecklistPdfUtils.generatePdf(
  template: template,
  patente: (_data?["patente"] ?? "").toString().trim().isEmpty
      ? null
      : _data!["patente"],
  userEmail: _data?["userEmail"] ?? "",
  answers: Map<String, dynamic>.from(_data?["answers"] ?? {}),
  observations: Map<String, dynamic>.from(_data?["observations"] ?? {}),
  textualAnswers:
      Map<String, dynamic>.from(_data?["textualAnswers"] ?? {}),
  hasDents: _data?["hasDents"] ?? false,
  damagePoints: Map<String, dynamic>.from(_data?["damagePoints"] ?? {}),
  operatorSignatureUrl: _data?["signatureUrl"],
  supervisorSignatureUrl: _data?["supervisorFirmaUrl"],
  supervisorNombre: _data?["supervisorNombre"],
  supervisorRut: _data?["supervisorRut"],
  validatedAt: _data?["fechaSupervisor"],
  createdAt: _data?["createdAt"],
  kilometraje: _data?['kilometraje'],

);


    _pdfPreviewBytes = pdfBytes;

    setState(() => _loadingPdf = false);
  }



 // ============================================================
// APROBAR CHECKLIST — FINAL
// ============================================================
Future<void> _approveChecklist() async {
  if (_saving) return;
  setState(() => _saving = true);

  String? sigUrl;

  try {
    // 1️⃣ Datos del supervisor
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userSnap = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    final supervisorNombre =
        userSnap.data()?["nombre"] ?? "Supervisor";
    final supervisorRut =
        userSnap.data()?["rut"] ?? "";

    // 2️⃣ Firma: guardada o nueva
    if (_useSavedSignature && _savedSignatureUrl != null) {
      sigUrl = _savedSignatureUrl;
    } else {
      final raw = await _supervisorSign.toPngBytes();
      if (raw == null || raw.isEmpty) {
        throw "Debes firmar o usar la firma guardada";
      }

      final finalSignature = await SignatureUtils.exportFinalSignature(
        signatureBytes: raw,
        nombre: supervisorNombre,
        rut: supervisorRut,
      );

      sigUrl =
          await CloudinaryService.uploadSignatureBytes(finalSignature!);

      // Guardar firma reutilizable
      await UserService.saveSignatureForUser(
        uid: uid,
        signatureUrl: sigUrl!,
      );
    }

    // 3️⃣ Guardar checklist
    final ref = FirebaseFirestore.instance
        .collection("checklists")
        .doc(widget.checklistId);

    await ref.update({
      "supervisorFirmaUrl": sigUrl,
      "estadoSupervisor": "APROBADO",
      "fechaSupervisor": FieldValue.serverTimestamp(),
      "supervisorNombre": supervisorNombre,
      "supervisorRut": supervisorRut,
    });

    // 4️⃣ Notificación supervisor
    final notiSnap = await FirebaseFirestore.instance
    .collection("notifications")
    .where("checklistId", isEqualTo: widget.checklistId)
    .where("targetRole", isEqualTo: "supervisor")
    .where("visible", isEqualTo: true)
    .get();

for (final doc in notiSnap.docs) {
  await doc.reference.update({
  "read": true,                 // 🔔 apaga badge
  "visible": false,             // 👁️ oculta en lista
  "estado": "completado",
  "fechaCompletado": FieldValue.serverTimestamp(),
});
}


    // 5️⃣ Notificación operador
    final checklistSnap = await ref.get();
    final data = checklistSnap.data()!;

    await FirebaseFirestore.instance.collection("notifications").add({
  "checklistId": widget.checklistId,
  "targetRole": "operador",
  "targetUid": data["userId"],   // 👈 usa SIEMPRE esto
  "tipo": "checklist_aprobado",
  "estado": "aprobado",
  "vehiculo": data["patente"] ?? "",
  "supervisorNombre": supervisorNombre,

  "read": false,                // 🔔 badge ON
  "visible": true,              // 👁️ se muestra en lista
  "fecha": FieldValue.serverTimestamp(),
});


    // 6️⃣ PDF + correo
    await _loadChecklist();
    await _generatePdfPreview();

    if (_pdfPreviewBytes == null) {
      throw "PDF no generado";
    }

    final response = await http.post(
      Uri.parse(
        "https://us-central1-invbunker.cloudfunctions.net/enviarChecklistPorCorreo",
      ),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "metadata": {
          "operadorEmail": data["userEmail"] ?? "",
          "operadorNombre":
              data["operadorNombre"] ?? data["userEmail"] ?? "",
          "supervisorNombre": supervisorNombre,
          "patente": data["patente"] ?? "",
        },
        "pdfBase64": base64Encode(_pdfPreviewBytes!),
      }),
    );

    debugPrint("📨 STATUS: ${response.statusCode}");

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Checklist aprobado y enviado")),
      );
      Navigator.pop(context);
    }
  } catch (e) {
    debugPrint("❌ ERROR approveChecklist: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error: $e")),
    );
  }

  if (mounted) setState(() => _saving = false);
}




  // ============================================================
  // UI
  // ============================================================
  @override
  Widget build(BuildContext context) {
    if (_loading || _currentUserRole == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Revisión del Checklist"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPdfPreview(),
          const SizedBox(height: 20),
          if (_currentUserRole == "supervisor") _buildSupervisorSignatureCard(context),
          const SizedBox(height: 16),
          if (_currentUserRole == "supervisor") _buildApproveButton(),
        ],
      ),
    );
  }

  Widget _buildPdfPreview() {
    if (_loadingPdf) {
      return const SizedBox(
        height: 500,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return SizedBox(
      height: 520,
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: PdfPreview(
          build: (format) async => _pdfPreviewBytes!,
          canChangeOrientation: false,
          canChangePageFormat: false,
          allowPrinting: false,
          allowSharing: false,
          useActions: false,
        ),
      ),
    );
  }

  Widget _buildSupervisorSignatureCard(BuildContext context) {
  final nombre = _supervisorNombre ?? 'Supervisor';
  final rut = (_supervisorRut ?? '').isEmpty ? '' : _supervisorRut!;

  return Column(
    children: [
      if (_savedSignatureUrl != null && !_useSavedSignature)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Firma guardada detectada",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                "Puedes usar tu firma guardada o firmar nuevamente.",
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text("Usar firma guardada"),
                    onPressed: () {
                      setState(() => _useSavedSignature = true);
                    },
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      setState(() => _useSavedSignature = false);
                    },
                    child: const Text("Firmar nuevamente"),
                  ),
                ],
              ),
            ],
          ),
        ),

      Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.verified_outlined, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'FIRMA DEL SUPERVISOR',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _useSavedSignature
                      ? Image.network(
                          _savedSignatureUrl!,
                          fit: BoxFit.contain,
                        )
                      : Signature(
                          controller: _supervisorSign,
                          backgroundColor: Colors.transparent,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      height: 1.5,
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(height: 4),
                    Text(nombre,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600)),
                    if (rut.isNotEmpty)
                      Text(rut, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}



  Widget _buildApproveButton() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: _saving ? null : _approveChecklist,
        icon: const Icon(Icons.check),
        label: Text(_saving ? "Guardando..." : "Aprobar y enviar"),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        ),
      ),
    );
  }
}
