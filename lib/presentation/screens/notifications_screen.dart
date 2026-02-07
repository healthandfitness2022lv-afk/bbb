import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../checklists/checklist_review_screen.dart';
import 'package:inventario_app/utils/current_user.dart';


class NotificationsDropdown extends StatelessWidget {
  final VoidCallback onClose;

  const NotificationsDropdown({
    super.key,
    required this.onClose,
  });

  @override
  
  Widget build(BuildContext context) {
    final isSupervisor = CurrentUser().role == "supervisor";
      return SizedBox(
      width: 380,
      height: 420,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: isSupervisor
    ? FirebaseFirestore.instance
        .collection("notifications")
        .where("targetRole", isEqualTo: "supervisor")
        .orderBy("fecha", descending: true)
        .limit(15)
        .snapshots()
    : FirebaseFirestore.instance
    .collection("notifications")
    .where("targetUid", isEqualTo: CurrentUser().uid)
    .orderBy("fecha", descending: true)
    .limit(15)
    .snapshots(),




        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

final notifications = snapshot.data!.docs;

// 👇 MARCAR COMO LEÍDAS
for (final doc in notifications) {
  final data = doc.data();
  if (data["read"] == false &&
      data["targetUid"] == CurrentUser().uid) {
    doc.reference.update({"read": true});
  }
}

          if (notifications.isEmpty) {
            return const Center(child: Text("Sin notificaciones"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: notifications.length,
            itemBuilder: (context, i) {
              final notiDoc = notifications[i];
              final noti = notiDoc.data();

              final checklistId = noti["checklistId"] ?? "";
              final operador = noti["operadorNombre"] ?? "Operador";
              final vehiculo = noti["vehiculo"] ?? "—";

              if (checklistId.isEmpty) {
                return const SizedBox.shrink();
              }

              /// 🔥 AHORA consultamos el checklist real
              return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection("checklists")
                    .doc(checklistId)
                    .snapshots(),
                builder: (context, checklistSnap) {
                  if (!checklistSnap.hasData) {
                    return const SizedBox.shrink();
                  }

                  final checklist = checklistSnap.data!.data();

                  if (checklist == null) {
                    return const SizedBox.shrink();
                  }

                  final signedByOperator =
    (checklist["signatureUrl"] ?? "").toString().isNotEmpty;

final signedBySupervisor =
    (checklist["supervisorFirmaUrl"] ?? "").toString().isNotEmpty;


                  late final Color estadoColor;
                  late final String estadoTexto;
                  late final IconData estadoIcon;

                  if (signedByOperator && signedBySupervisor) {
                    estadoColor = Colors.green;
                    estadoTexto = "Completado";
                    estadoIcon = Icons.verified;
                  } else if (signedByOperator) {
                    estadoColor = Colors.orange;
                    estadoTexto = "Pendiente supervisor";
                    estadoIcon = Icons.pending_actions;
                  } else {
                    estadoColor = Colors.red;
                    estadoTexto = "Incompleto";
                    estadoIcon = Icons.cancel;
                  }

                  final isAprobado = noti["estado"] == "aprobado";
final supervisor = noti["supervisorNombre"] ?? "tu supervisor";

return Card(
  elevation: 2,
  margin: const EdgeInsets.only(bottom: 8),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  ),
  child: ListTile(
    dense: true,
    leading: Icon(
      isAprobado ? Icons.mark_email_read : estadoIcon,
      color: isAprobado ? Colors.green : estadoColor,
    ),
    title: Text(
      isAprobado
          ? "📄 Documento validado"
          : "Checklist de $operador",
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    ),
    subtitle: Text(
      isAprobado
          ? "Tu supervisor $supervisor ha firmado tu documento.\n"
            "Revisa tu correo para el respaldo."
          : "Vehículo: $vehiculo",
      style: const TextStyle(fontSize: 12),
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: (isAprobado ? Colors.green : estadoColor).withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isAprobado ? Colors.green : estadoColor,
            ),
          ),
          child: Text(
            isAprobado ? "Aprobado" : estadoTexto,
            style: TextStyle(
              color: isAprobado ? Colors.green : estadoColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        /// 🗑️ SOLO SI ESTÁ COMPLETADO
        if (signedByOperator && signedBySupervisor)
          IconButton(
            icon: const Icon(
              Icons.delete,
              size: 18,
              color: Colors.grey,
            ),
            tooltip: "Eliminar notificación",
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection("notifications")
                  .doc(notiDoc.id)
                  .delete();
            },
          ),
      ],
    ),
    onTap: () {
  onClose(); // cerrar overlay

  // 👉 SOLO el supervisor navega al detalle
  if (CurrentUser().role == "supervisor") {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => ChecklistReviewScreen(
          checklistId: checklistId,
        ),
      ),
    );
  }

  // 👉 operador: NO hace nada (solo informativo)
},

  ),
);

                },
              );
            },
          );
        },
      ),
    );
  }
}
