import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import 'package:inventario_app/models/checklist_models.dart';
import 'package:inventario_app/utils/checklist_pdf_utils.dart';
import 'package:inventario_app/utils/equipo_icons.dart';

class ChecklistsDelDiaScreen extends StatefulWidget {
  const ChecklistsDelDiaScreen({super.key});

  @override
  State<ChecklistsDelDiaScreen> createState() =>
      _ChecklistsDelDiaScreenState();
}

class _ChecklistsDelDiaScreenState extends State<ChecklistsDelDiaScreen> {
  DateTime _selectedDate = DateTime.now();

  /// Cache patente → tipo
  final Map<String, String> _tipoPorPatente = {};

  @override
  void initState() {
    super.initState();
    _cargarTiposVehiculos();
  }

  // ============================================================
  // 🔥 Cargar equipos una sola vez
  // ============================================================
  Future<void> _cargarTiposVehiculos() async {
    final snap = await FirebaseFirestore.instance
        .collection("equipos")
        .get();

    for (final doc in snap.docs) {
      final data = doc.data();
      final patente = (data["patente"] ?? "").toString().trim();
      final tipo = (data["tipo"] ?? "").toString().trim();

      if (patente.isNotEmpty && tipo.isNotEmpty) {
        _tipoPorPatente[patente] = tipo;
      }
    }

    setState(() {});
  }

  Timestamp _startOfDay(DateTime date) =>
      Timestamp.fromDate(DateTime(date.year, date.month, date.day, 0, 0, 0));

  Timestamp _endOfDay(DateTime date) =>
      Timestamp.fromDate(
          DateTime(date.year, date.month, date.day, 23, 59, 59));

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      locale: const Locale("es", "ES"),
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // ============================================================
  // 📄 VER PDF EN LÍNEA
  // ============================================================
  Future<void> _verPdfChecklist(
  BuildContext context,
  Map<String, dynamic> data,
) async {
  showDialog(
    context: context,
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: FutureBuilder<Uint8List>(
        future: _generarPdf(data),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 500,
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final pdfBytes = snapshot.data!;

          return SizedBox(
            height: 650,
            width: 420,
            child: Column(
              children: [
                // -----------------------
                // PREVIEW PDF
                // -----------------------
                Expanded(
                  child: PdfPreview(
                    build: (_) async => pdfBytes,
                    canChangeOrientation: false,
                    canChangePageFormat: false,
                    allowPrinting: false,
                    allowSharing: false,
                    useActions: false,
                  ),
                ),

                const Divider(height: 1),

                // -----------------------
                // BOTONES
                // -----------------------
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("Cerrar"),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.download),
                        label: const Text("Descargar PDF"),
                        onPressed: () async {
                          await Printing.sharePdf(
                            bytes: pdfBytes,
                            filename:
                                "checklist_${data["patente"] ?? "documento"}.pdf",
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}


  // ============================================================
  // 🧾 GENERAR PDF (MISMA LÓGICA QUE EL CORREO)
  // ============================================================
  Future<Uint8List> _generarPdf(Map<String, dynamic> data) async {
    final templateSnap = await FirebaseFirestore.instance
        .collection("checklist_templates")
        .doc(data["templateId"])
        .get();

    final template = ChecklistTemplate.fromMap(
      templateSnap.id,
      templateSnap.data()!,
    );

    template.normalizeQuestionIds();

    return ChecklistPdfUtils.generatePdf(
      template: template,
      patente: data["patente"],
      userEmail: data["userEmail"] ?? "",
      answers: Map<String, dynamic>.from(data["answers"] ?? {}),
      observations: Map<String, dynamic>.from(data["observations"] ?? {}),
      textualAnswers:
          Map<String, dynamic>.from(data["textualAnswers"] ?? {}),
      hasDents: data["hasDents"] ?? false,
      damagePoints:
          Map<String, dynamic>.from(data["damagePoints"] ?? {}),
      operatorSignatureUrl: data["signatureUrl"],
      supervisorSignatureUrl: data["supervisorFirmaUrl"],
      createdAt: data["createdAt"],
      validatedAt: data["fechaSupervisor"],
      kilometraje: data['kilometraje'],




    );
  }

  // ============================================================
  // UI
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final fechaTexto =
        DateFormat("dd-MM-yyyy").format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Text("Checklists del día ($fechaTexto)"),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: "Cambiar fecha",
            onPressed: _pickDate,
          ),
        ],
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("checklists")
            .where("estadoSupervisor", isEqualTo: "APROBADO")
            .where("fechaSupervisor",
                isGreaterThanOrEqualTo:
                    _startOfDay(_selectedDate))
            .where("fechaSupervisor",
                isLessThanOrEqualTo:
                    _endOfDay(_selectedDate))
            .orderBy("fechaSupervisor", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || _tipoPorPatente.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "No hay checklists aprobados en esta fecha.",
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final data =
                  docs[i].data() as Map<String, dynamic>;

              final operador =
                  data["operadorNombre"] ?? "Operador";
              final patente =
                  (data["patente"] ?? "-").toString().trim();
              final tipo =
                  _tipoPorPatente[patente] ?? "Desconocido";

              final fecha =
                  (data["fechaSupervisor"] as Timestamp).toDate();
              final hora =
                  DateFormat("HH:mm").format(fecha);

              return Card(
                elevation: 3,
                margin:
                    const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                          color: Colors.grey.shade300),
                    ),
                    child: ClipOval(
                      child: buildTipoIcon(tipo, size: 40),
                    ),
                  ),

                  title: Text(
                    "$patente · $tipo",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold),
                  ),

                  subtitle: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text("Operador: $operador"),
                      Text("Hora aprobación: $hora"),
                      const Text(
                        "Estado: APROBADO",
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  // 👀 BOTÓN PDF
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.redAccent,
                    ),
                    tooltip: "Ver PDF",
                    onPressed: () =>
                        _verPdfChecklist(context, data),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
