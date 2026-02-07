import 'package:cloud_firestore/cloud_firestore.dart';

class Equipo {
  final String id;

  /// ID de tipo: sprinter, camioneta, camion_pluma, etc.
  final String tipo;

  final String marca;
  final String modelo;

  final int? anio;
  final String? patente;
  final String? seguro;

  /// Capacidad en toneladas
  final double? capacidadTon;

  final DateTime? revisionTecnica;

  /// ¿Está acreditado o no?
  final bool acreditada;

  /// Fecha de acreditación (opcional)
  final DateTime? acreditacionFecha;

  /// Vencimiento de la acreditación (opcional)
  final DateTime? acreditacionVencimiento;

  final String? proveedor;

  /// Estado general (lo dejamos por si después quieres más detalle)
  final String estado; // operativo / en_mantencion / fuera_servicio

  /// ¿Está operativa? (switch que quieres en UI)
  final bool operativa;

  final String? fotoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Equipo({
    required this.id,
    required this.tipo,
    required this.marca,
    required this.modelo,
    this.anio,
    this.patente,
    this.seguro,
    this.capacidadTon,
    this.revisionTecnica,
    this.acreditada = false,
    this.acreditacionFecha,
    this.acreditacionVencimiento,
    this.proveedor,
    this.estado = 'operativo',
    this.operativa = true,
    this.fotoUrl,
    this.createdAt,
    this.updatedAt,
  });

  // ---------- fromMap ----------
  factory Equipo.fromMap(String id, Map<String, dynamic> data) {
    DateTime? _toDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      return null;
    }

    double? _toDouble(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }

    final String estadoRaw = (data['estado'] ?? 'operativo').toString();

    return Equipo(
      id: id,
      tipo: (data['tipo'] ?? '').toString(),
      marca: (data['marca'] ?? '').toString(),
      modelo: (data['modelo'] ?? '').toString(),
      anio: data['anio'] is int
          ? data['anio'] as int
          : (data['anio'] is String ? int.tryParse(data['anio']) : null),
      patente: data['patente'] as String?,
      seguro: data['seguro'] as String?,
      capacidadTon: _toDouble(data['capacidadTon']),
      revisionTecnica: _toDate(data['revisionTecnica']),
      acreditada: data['acreditada'] as bool? ??
          (data['acreditacionFecha'] != null), // fallback viejo
      acreditacionFecha: _toDate(data['acreditacionFecha']),
      acreditacionVencimiento: _toDate(data['acreditacionVencimiento']),
      proveedor: data['proveedor'] as String?,
      estado: estadoRaw,
      operativa: data['operativa'] as bool? ?? (estadoRaw == 'operativo'),
      fotoUrl: data['fotoUrl'] as String?,
      createdAt: _toDate(data['createdAt']),
      updatedAt: _toDate(data['updatedAt']),
    );
  }

  // ---------- toMap ----------
  Map<String, dynamic> toMap() {
    Timestamp? _toTimestamp(DateTime? value) =>
        value != null ? Timestamp.fromDate(value) : null;

    return {
      'tipo': tipo,
      'marca': marca,
      'modelo': modelo,
      'anio': anio,
      'patente': patente,
      'seguro': seguro,
      'capacidadTon': capacidadTon,
      'revisionTecnica': _toTimestamp(revisionTecnica),
      'acreditada': acreditada,
      'acreditacionFecha': _toTimestamp(acreditacionFecha),
      'acreditacionVencimiento': _toTimestamp(acreditacionVencimiento),
      'proveedor': proveedor,
      'estado': estado,
      'operativa': operativa,
      'fotoUrl': fotoUrl,
      'createdAt': _toTimestamp(createdAt),
      'updatedAt': _toTimestamp(updatedAt),
    };
  }

  // ---------- copyWith ----------
  Equipo copyWith({
    String? tipo,
    String? marca,
    String? modelo,
    int? anio,
    String? patente,
    String? seguro,
    double? capacidadTon,
    DateTime? revisionTecnica,
    bool? acreditada,
    DateTime? acreditacionFecha,
    DateTime? acreditacionVencimiento,
    String? proveedor,
    String? estado,
    bool? operativa,
    String? fotoUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Equipo(
      id: id,
      tipo: tipo ?? this.tipo,
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      anio: anio ?? this.anio,
      patente: patente ?? this.patente,
      seguro: seguro ?? this.seguro,
      capacidadTon: capacidadTon ?? this.capacidadTon,
      revisionTecnica: revisionTecnica ?? this.revisionTecnica,
      acreditada: acreditada ?? this.acreditada,
      acreditacionFecha: acreditacionFecha ?? this.acreditacionFecha,
      acreditacionVencimiento:
          acreditacionVencimiento ?? this.acreditacionVencimiento,
      proveedor: proveedor ?? this.proveedor,
      estado: estado ?? this.estado,
      operativa: operativa ?? this.operativa,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
