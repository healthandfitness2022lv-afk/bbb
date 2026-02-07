import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:inventario_app/presentation/checklists/checklist_templates.dart';
import 'package:printing/printing.dart';
import 'package:inventario_app/utils/checklist_pdf_utils.dart';

class MyChecklistsScreen extends StatelessWidget {
  const MyChecklistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis checklists'),
      ),
      body: user == null
          ? const Center(
              child: Text('No hay usuario autenticado'),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('checklists')
                  .where('userId', isEqualTo: user.uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error al cargar: ${snapshot.error}'),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('Aún no has enviado checklists.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final templateId = (data['templateId'] ?? '').toString().trim();
                    final templateName =
                        data['templateName'] as String? ?? 'Checklist';

                    final createdAt = data['createdAt'] as Timestamp?;
                    final fecha = createdAt?.toDate();
                    final fechaStr = fecha != null
                        ? '${fecha.day.toString().padLeft(2, '0')}-'
                            '${fecha.month.toString().padLeft(2, '0')}-'
                            '${fecha.year} '
                            '${fecha.hour.toString().padLeft(2, '0')}:'
                            '${fecha.minute.toString().padLeft(2, '0')}'
                        : 'Sin fecha';

                    // Patente guardada en el checklist
                    final String patente =
                        (data['patente'] ?? '').toString().trim();

                   return Card(
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  ),
  child: ListTile(
    title: Text(templateName),

    subtitle: Text(
      'Fecha: $fechaStr'
      '${patente.isNotEmpty ? '\nPatente: $patente' : ''}',
    ),

    // =====================================================
    //                    ESTADO (ICONOS)
    // =====================================================
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Firma del operador
        Tooltip(
          message: (data["signatureUrl"] ?? "").toString().isNotEmpty
              ? "Firmado por operador"
              : "Sin firma del operador",
          child: Icon(
            Icons.edit_document,
            color: (data["signatureUrl"] ?? "").toString().isNotEmpty
                ? Colors.blue
                : Colors.grey,
            size: 24,
          ),
        ),

        const SizedBox(width: 8),

        // Firma del supervisor
        Tooltip(
          message: (data["supervisorFirmaUrl"] ?? "").toString().isNotEmpty
              ? "Aprobado por supervisor"
              : "Pendiente de supervisor",
          child: Icon(
            Icons.verified,
            color: (data["supervisorFirmaUrl"] ?? "").toString().isNotEmpty
                ? Colors.green
                : Colors.grey,
            size: 26,
          ),
        ),
      ],
    ),

    // =====================================================
    //                     ON TAP
    // =====================================================
    onTap: () async {
      if (templateId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Este checklist no tiene plantilla asociada.'),
          ),
        );
        return;
      }

      try {
        final template = await loadChecklistTemplateFromFirestore(templateId);

        if (template == null) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No se encontró la plantilla de este checklist.'),
              ),
            );
          }
          return;
        }

        // ---------- Elegir acción ----------
        if (!context.mounted) return;
        final option = await showModalBottomSheet<String>(
          context: context,
          builder: (ctx) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.picture_as_pdf),
                    title: const Text('Exportar a PDF'),
                    onTap: () => Navigator.pop(ctx, 'pdf'),
                  ),
                ],
              ),
            );
          },
        );
     if (option == 'pdf') {
          if (!context.mounted) return;

         final pdfBytes = await ChecklistPdfUtils.generatePdf(
  template: template,
  patente: (data["patente"] ?? "").toString().trim().isEmpty? null: data["patente"],
  userEmail: data["userEmail"] ?? "",
  answers: Map<String, dynamic>.from(data["answers"] ?? {}),
  observations: Map<String, dynamic>.from(data["observations"] ?? {}),
  textualAnswers: Map<String, dynamic>.from(data["textualAnswers"] ?? {}),
  validatedAt: data["fechaSupervisor"],
  hasDents: data["hasDents"] ?? false,
  damagePoints: Map<String, dynamic>.from(data["damagePoints"] ?? {}),
  operatorSignatureUrl: data["signatureUrl"],
  supervisorSignatureUrl: data["supervisorFirmaUrl"],
  createdAt: data["createdAt"],
  kilometraje: data['kilometraje'],

);

          final fileName =
              'checklist_${patente}_${DateTime.now().millisecondsSinceEpoch}.pdf';

          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PdfPreview(
                build: (format) async => pdfBytes,
                pdfFileName: fileName,
                canChangeOrientation: false,
                canChangePageFormat: false,
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error cargando plantilla: $e'),
            ),
          );
        }
      }
    },
  ),
);

                  },
                );
              },
            ),
    );
  }
}
