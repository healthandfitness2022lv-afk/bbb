import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/equipo.dart';

class EquiposManager {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String collectionPath = 'equipos';

  CollectionReference get _col => _db.collection(collectionPath);

  /// Crea un nuevo equipo en Firestore y devuelve la instancia creada
  Future<Equipo> crearEquipo({
    required String tipo,
    required String marca,
    required String modelo,
    int? anio,
    String? patente,
    String? seguro,
    double? capacidadTon,
    DateTime? revisionTecnica,
    bool acreditada = false,
    DateTime? acreditacionFecha,
    DateTime? acreditacionVencimiento,
    String? proveedor,
    String estado = 'operativo',
    bool operativa = true,
    String? fotoUrl,
  }) async {
    final now = DateTime.now();
    final docRef = _col.doc(); // id automático

    final equipo = Equipo(
      id: docRef.id,
      tipo: tipo,
      marca: marca,
      modelo: modelo,
      anio: anio,
      patente: patente,
      seguro: seguro,
      capacidadTon: capacidadTon,
      revisionTecnica: revisionTecnica,
      acreditada: acreditada,
      acreditacionFecha: acreditacionFecha,
      acreditacionVencimiento: acreditacionVencimiento,
      proveedor: proveedor,
      estado: estado,
      operativa: operativa,
      fotoUrl: fotoUrl,
      createdAt: now,
      updatedAt: now,
    );

    await docRef.set(equipo.toMap());
    return equipo;
  }

  /// Actualiza un equipo existente (usa equipo.id como docId)
  Future<void> actualizarEquipo(Equipo equipo) async {
    final now = DateTime.now();
    final data = equipo.copyWith(updatedAt: now).toMap();
    await _col.doc(equipo.id).update(data);
  }

  /// Elimina un equipo por id (borrado físico)
  Future<void> eliminarEquipo(String id) async {
    await _col.doc(id).delete();
  }

  /// Obtiene un equipo por id (o null si no existe)
  Future<Equipo?> getEquipoById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>;
    return Equipo.fromMap(doc.id, data);
  }

  /// Stream en tiempo real de todos los equipos
  Stream<List<Equipo>> watchEquipos() {
    return _col.orderBy('tipo').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Equipo.fromMap(doc.id, data);
      }).toList();
    });
  }

  /// Stream filtrado por tipo
  Stream<List<Equipo>> watchEquiposPorTipo(String tipo) {
    return _col.where('tipo', isEqualTo: tipo).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Equipo.fromMap(doc.id, data);
      }).toList();
    });
  }
}
