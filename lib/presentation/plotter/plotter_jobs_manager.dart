import 'package:cloud_firestore/cloud_firestore.dart';
import 'plotter_job.dart';

class PlotterJobsManager {
  final _col = FirebaseFirestore.instance.collection('plotter_jobs');
  final _db = FirebaseFirestore.instance;

  Future<void> addJob(PlotterJob job) async {
    await _col.add(job.toMap());
  }

  Future<void> updateJob(PlotterJob job) async {
    // 🔥 Reemplaza todo el documento, pero sin borrar createdBy ni campos que no envíes
    await _db
        .collection('plotter_jobs')
        .doc(job.id)
        .set(job.toMap(), SetOptions(merge: true));
  }

  Stream<List<PlotterJob>> jobsStream() {
    return _col
        .orderBy('fecha', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PlotterJob.fromDoc).toList());
  }
}
