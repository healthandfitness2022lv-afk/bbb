import 'package:cloud_firestore/cloud_firestore.dart';

class Senaletica {
  final String id;
  final String nombre;
  final String? descripcion;
  final String? imagenUrl; // Cloudinary (opcional)

  Senaletica({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.imagenUrl,
  });

  factory Senaletica.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Senaletica(
      id: doc.id,
      nombre: data['nombre'] ?? '',
      descripcion: data['descripcion'],
      imagenUrl: data['imagenUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'imagenUrl': imagenUrl,
    };
  }
}
