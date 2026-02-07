import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  static Future<void> saveSignatureForUser({
    required String uid,
    required String signatureUrl,
  }) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set({
      'signature': {
        'url': signatureUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }
    }, SetOptions(merge: true));
  }
}
