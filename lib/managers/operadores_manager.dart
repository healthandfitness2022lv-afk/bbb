import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/operador.dart';

class OperadoresManager {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String collectionPath = 'operadores';

  CollectionReference get _col => _db.collection(collectionPath);

  /// Crea un nuevo operador y devuelve la instancia creada
  Future<Operador> crearOperador({
    required String uidAuth,
    required String nombreCompleto,
    required String rut,
    required String cargo,
    required String areaTrabajo,
    required String empresa,
    String? telefono,
    String? email,
  }) async {
    final now = DateTime.now();
    final docRef = _col.doc(); // ID automático

   final operador = Operador(
  id: docRef.id,
  uidAuth: uidAuth,
  nombreCompleto: nombreCompleto,
  rut: rut,
  cargo: cargo,
  areaTrabajo: areaTrabajo,
  empresa: empresa,
  telefono: telefono,
  email: email,
  especialidad: null,
  licenciaMunicipal: null,
  licenciaMunicipalVencimiento: null,
  licenciaInterna: null,
  licenciaInternaVencimiento: null,
  activo: true,
  createdAt: now,
  updatedAt: now,

  /// ⭐ ESTO FALTABA
  equiposAsignados: const [],
);




    await docRef.set(operador.toMap());
    return operador;
  }

  /// Actualiza todos los campos de un operador existente
  Future<void> actualizarOperador(Operador operador) async {
  final now = DateTime.now();

  final data = operador.toMap();
  data['updatedAt'] = Timestamp.fromDate(now);

  await _col.doc(operador.id).update(data);
}


  /// Cambia el estado activo/inactivo de un operador
  Future<void> cambiarEstadoActivo(String operadorId, bool activo) async {
    final now = DateTime.now();

    await _col.doc(operadorId).update({
      'activo': activo,
      'updatedAt': Timestamp.fromDate(now),
    });
  }

  /// Elimina físicamente un operador (en general es mejor desactivar)
  Future<void> eliminarOperador(String operadorId) async {
    await _col.doc(operadorId).delete();
  }

  /// Obtiene un operador por ID de documento
  Future<Operador?> getOperadorById(String operadorId) async {
    final doc = await _col.doc(operadorId).get();
    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>;
    return Operador.fromMap(doc.id, data);
  }

  /// Obtiene un operador por UID de Firebase Auth
  Future<Operador?> getOperadorByUidAuth(String uidAuth) async {
    final query = await _col
        .where('uidAuth', isEqualTo: uidAuth)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    final data = doc.data() as Map<String, dynamic>;
    return Operador.fromMap(doc.id, data);
  }

  /// Stream de todos los operadores (opcionalmente solo activos)
  Stream<List<Operador>> watchOperadores({bool soloActivos = false}) {
    Query query = _col.orderBy('nombreCompleto');

    if (soloActivos) {
      query = query.where('activo', isEqualTo: true);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Operador.fromMap(doc.id, data);
      }).toList();
    });
  }

  /// Stream de operadores filtrados por área de trabajo
  Stream<List<Operador>> watchOperadoresPorArea(String areaTrabajo,
      {bool soloActivos = true}) {
    Query query = _col.where('areaTrabajo', isEqualTo: areaTrabajo);

    if (soloActivos) {
      query = query.where('activo', isEqualTo: true);
    }

    query = query.orderBy('nombreCompleto');

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Operador.fromMap(doc.id, data);
      }).toList();
    });
  }
}
