import 'package:cloud_firestore/cloud_firestore.dart';

class Operador {
  final String id;
  final String uidAuth;
  final String nombreCompleto;
  final String rut;
  final String cargo;
  final String areaTrabajo;
  final String empresa;

  final String? telefono;
  final String? email;

  final String? especialidad;

  final String? licenciaMunicipal;
  final DateTime? licenciaMunicipalVencimiento;

  final String? licenciaInterna;
  final DateTime? licenciaInternaVencimiento;

  final bool activo;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// NUEVO CAMPO: lista de patentes asignadas al operador
  final List<String> equiposAsignados;

  Operador({
    required this.id,
    required this.uidAuth,
    required this.nombreCompleto,
    required this.rut,
    required this.cargo,
    required this.areaTrabajo,
    required this.empresa,
    this.telefono,
    this.email,
    this.especialidad,
    this.licenciaMunicipal,
    this.licenciaMunicipalVencimiento,
    this.licenciaInterna,
    this.licenciaInternaVencimiento,
    required this.activo,
    required this.createdAt,
    required this.updatedAt,
    required this.equiposAsignados,
  });

  // ============================================================
  // COPYWITH
  // ============================================================
  Operador copyWith({
    String? nombreCompleto,
    String? rut,
    String? cargo,
    String? areaTrabajo,
    String? empresa,
    String? telefono,
    String? email,
    String? especialidad,
    String? licenciaMunicipal,
    DateTime? licenciaMunicipalVencimiento,
    String? licenciaInterna,
    DateTime? licenciaInternaVencimiento,
    bool? activo,
    List<String>? equiposAsignados,
  }) {
    return Operador(
      id: id,
      uidAuth: uidAuth,
      nombreCompleto: nombreCompleto ?? this.nombreCompleto,
      rut: rut ?? this.rut,
      cargo: cargo ?? this.cargo,
      areaTrabajo: areaTrabajo ?? this.areaTrabajo,
      empresa: empresa ?? this.empresa,
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      especialidad: especialidad ?? this.especialidad,
      licenciaMunicipal: licenciaMunicipal ?? this.licenciaMunicipal,
      licenciaMunicipalVencimiento:
          licenciaMunicipalVencimiento ?? this.licenciaMunicipalVencimiento,
      licenciaInterna: licenciaInterna ?? this.licenciaInterna,
      licenciaInternaVencimiento:
          licenciaInternaVencimiento ?? this.licenciaInternaVencimiento,
      activo: activo ?? this.activo,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      equiposAsignados: equiposAsignados ?? this.equiposAsignados,
    );
  }

  // ============================================================
  // TO MAP
  // ============================================================
  Map<String, dynamic> toMap() {
    return {
      'uidAuth': uidAuth,
      'nombreCompleto': nombreCompleto,
      'rut': rut,
      'cargo': cargo,
      'areaTrabajo': areaTrabajo,
      'empresa': empresa,
      'telefono': telefono,
      'email': email,
      'especialidad': especialidad,
      'licenciaMunicipal': licenciaMunicipal,
      'licenciaMunicipalVencimiento':
          licenciaMunicipalVencimiento != null ? Timestamp.fromDate(licenciaMunicipalVencimiento!) : null,
      'licenciaInterna': licenciaInterna,
      'licenciaInternaVencimiento':
          licenciaInternaVencimiento != null ? Timestamp.fromDate(licenciaInternaVencimiento!) : null,
      'activo': activo,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),

      // ⭐ NUEVO CAMPO EN FIRESTORE
      'equiposAsignados': equiposAsignados,
    };
  }

  // ============================================================
  // FROM MAP
  // ============================================================
  static Operador fromMap(String id, Map<String, dynamic> map) {
    return Operador(
      id: id,
      uidAuth: map['uidAuth'] ?? '',
      nombreCompleto: map['nombreCompleto'] ?? '',
      rut: map['rut'] ?? '',
      cargo: map['cargo'] ?? '',
      areaTrabajo: map['areaTrabajo'] ?? '',
      empresa: map['empresa'] ?? '',
      telefono: map['telefono'],
      email: map['email'],
      especialidad: map['especialidad'],
      licenciaMunicipal: map['licenciaMunicipal'],
      licenciaMunicipalVencimiento:
          map['licenciaMunicipalVencimiento'] != null
              ? (map['licenciaMunicipalVencimiento'] as Timestamp).toDate()
              : null,
      licenciaInterna: map['licenciaInterna'],
      licenciaInternaVencimiento:
          map['licenciaInternaVencimiento'] != null
              ? (map['licenciaInternaVencimiento'] as Timestamp).toDate()
              : null,
      activo: map['activo'] ?? true,
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),

      // ⭐ SI NO EXISTE EL CAMPO, CREAR UNO VACÍO
      equiposAsignados: map['equiposAsignados'] != null
          ? List<String>.from(map['equiposAsignados'])
          : <String>[],
    );
  }
}
