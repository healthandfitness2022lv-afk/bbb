import 'package:cloud_firestore/cloud_firestore.dart';

/// ------------------------------------------------------------
/// 📌 ITEM de señalética dentro de una solicitud
/// ------------------------------------------------------------
class PlotterJobItem {
  final String senaleticaId;
  final String nombre;
  final int cantidad;

  // 🔧 NUEVOS CAMPOS
  final double anchoCm;
  final double altoCm;
  final String tipo; // gigantografia | señaletica | sticker | tarjeta

  PlotterJobItem({
    required this.senaleticaId,
    required this.nombre,
    required this.cantidad,
    required this.anchoCm,
    required this.altoCm,
    required this.tipo,
  });

  Map<String, dynamic> toMap() {
    return {
      'senaleticaId': senaleticaId,
      'nombre': nombre,
      'cantidad': cantidad,
      'anchoCm': anchoCm,
      'altoCm': altoCm,
      'tipo': tipo,
    };
  }

  factory PlotterJobItem.fromMap(Map<String, dynamic> data) {
    return PlotterJobItem(
      senaleticaId: data['senaleticaId'] ?? '',
      nombre: data['nombre'] ?? '',
      cantidad: _parseInt(data['cantidad']),
      anchoCm: _parseDouble(data['anchoCm']),
      altoCm: _parseDouble(data['altoCm']),
      tipo: data['tipo'] ?? 'señaletica',
    );
  }

  static int _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v?.toString() ?? '0') ?? 0;
  }

  static double _parseDouble(dynamic v) {
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v?.toString() ?? '0') ?? 0.0;
  }
}

/// ------------------------------------------------------------
/// 📌 SOLICITUD COMPLETA
/// ------------------------------------------------------------
class PlotterJob {
  final String id;
  final DateTime fecha;

  final String departamento;
  final String solicitante;
  final String jefeDepartamento;

  final bool aprobadoAdminContrato;
  final bool aprobadoJefeAdministrativo;

  final String? solicitudFotoUrl;
  final String? observaciones;

  final List<PlotterJobItem> items;

  final String createdBy;
  final DateTime createdAt;

  PlotterJob({
    required this.id,
    required this.fecha,
    required this.departamento,
    required this.solicitante,
    required this.jefeDepartamento,
    required this.aprobadoAdminContrato,
    required this.aprobadoJefeAdministrativo,
    this.solicitudFotoUrl,
    this.observaciones,
    required this.items,
    required this.createdBy,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'fecha': Timestamp.fromDate(fecha),
      'departamento': departamento,
      'solicitante': solicitante,
      'jefeDepartamento': jefeDepartamento,
      'aprobadoAdminContrato': aprobadoAdminContrato,
      'aprobadoJefeAdministrativo': aprobadoJefeAdministrativo,
      'solicitudFotoUrl': solicitudFotoUrl,
      'observaciones': observaciones,
      'items': items.map((e) => e.toMap()).toList(),
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory PlotterJob.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final parsedItems = <PlotterJobItem>[];
    final rawItems = data['items'];

    if (rawItems is List) {
      for (final e in rawItems) {
        if (e is Map<String, dynamic>) {
          try {
            parsedItems.add(PlotterJobItem.fromMap(e));
          } catch (_) {}
        }
      }
    }

    return PlotterJob(
      id: doc.id,
      fecha: (data['fecha'] as Timestamp).toDate(),
      departamento: data['departamento'] ?? '',
      solicitante: data['solicitante'] ?? '',
      jefeDepartamento: data['jefeDepartamento'] ?? '',
      aprobadoAdminContrato: data['aprobadoAdminContrato'] ?? false,
      aprobadoJefeAdministrativo:
          data['aprobadoJefeAdministrativo'] ?? false,
      solicitudFotoUrl: data['solicitudFotoUrl'],
      observaciones: data['observaciones'],
      items: parsedItems,
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  PlotterJob copyWith({
    DateTime? fecha,
    String? departamento,
    String? solicitante,
    String? jefeDepartamento,
    bool? aprobadoAdminContrato,
    bool? aprobadoJefeAdministrativo,
    String? solicitudFotoUrl,
    String? observaciones,
    List<PlotterJobItem>? items,
  }) {
    return PlotterJob(
      id: id,
      fecha: fecha ?? this.fecha,
      departamento: departamento ?? this.departamento,
      solicitante: solicitante ?? this.solicitante,
      jefeDepartamento: jefeDepartamento ?? this.jefeDepartamento,
      aprobadoAdminContrato:
          aprobadoAdminContrato ?? this.aprobadoAdminContrato,
      aprobadoJefeAdministrativo:
          aprobadoJefeAdministrativo ?? this.aprobadoJefeAdministrativo,
      solicitudFotoUrl: solicitudFotoUrl ?? this.solicitudFotoUrl,
      observaciones: observaciones ?? this.observaciones,
      items: items ?? this.items,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }
}
