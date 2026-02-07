import 'package:cloud_firestore/cloud_firestore.dart';
import 'senaletica.dart';

class SenaleticasManager {
  final _col = FirebaseFirestore.instance.collection('senaleticas');

  Stream<List<Senaletica>> streamAll() {
    return _col.orderBy('nombre').snapshots().map(
          (snap) => snap.docs.map(Senaletica.fromDoc).toList(),
        );
  }

  Future<Senaletica> getSenaleticaById(String id) async {
  final doc = await FirebaseFirestore.instance
    .collection("senaleticas")
    .doc(id)
    .get();

  return Senaletica.fromDoc(doc);
}


  Future<void> updateSenaleticaImage(String id, String imagenUrl) async {
  await FirebaseFirestore.instance
      .collection('senaleticas')
      .doc(id)
      .update({'imagenUrl': imagenUrl});
}


  Future<List<Senaletica>> getAllOnce() async {
    final snap = await _col.orderBy('nombre').get();
    return snap.docs.map(Senaletica.fromDoc).toList();
  }

  Future<void> addSenaletica(Senaletica s) async {
  final doc = _col.doc(); // genera un ID real
  final data = s.toMap();
  data['id'] = doc.id; // asignamos el ID correcto

  await doc.set(data);
}

}
