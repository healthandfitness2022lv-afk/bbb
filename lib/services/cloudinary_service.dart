import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // 👈 FALTA ESTO

class CloudinaryService {
  static const String cloudName = 'detliykh6';
  static const String uploadPreset =
      'productos_preset'; // usa el preset que tengas

  static Future<String?> uploadSignatureBytes(Uint8List bytes) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = 'checklists/firmas'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: 'firma_${DateTime.now().millisecondsSinceEpoch}.png',
          contentType: MediaType('image', 'png'), // 👈 AHORA SÍ FUNCIONA
        ),
      );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200 && response.statusCode != 201) {
      print('Cloudinary ERROR [${response.statusCode}]: ${response.body}');
      throw Exception('Error al subir firma a Cloudinary');
    }

    final body = jsonDecode(response.body);
    return body['secure_url'];
  }

  static Future<String?> uploadImageBytes(
  Uint8List bytes, {
  String folder = 'checklists/fotos',
}) async {
  final uri = Uri.parse(
    'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
  );

  final request = http.MultipartRequest('POST', uri)
    ..fields['upload_preset'] = uploadPreset
    ..fields['folder'] = folder
    ..files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: 'img_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );

  final streamed = await request.send();
  final response = await http.Response.fromStream(streamed);

  if (response.statusCode != 200 && response.statusCode != 201) {
    print('Cloudinary ERROR [${response.statusCode}]: ${response.body}');
    throw Exception('Error al subir imagen a Cloudinary');
  }

  final body = jsonDecode(response.body);
  return body['secure_url'];
}




  static Future<String?> uploadProfilePhoto(Uint8List bytes) async {
  final uri = Uri.parse(
    'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
  );

  final request = http.MultipartRequest('POST', uri)
    ..fields['upload_preset'] = uploadPreset
    ..fields['folder'] = 'profile_photo'
    ..files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: 'perfil_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );

  final streamed = await request.send();
  final response = await http.Response.fromStream(streamed);

  if (response.statusCode != 200 && response.statusCode != 201) {
    print('Cloudinary ERROR [${response.statusCode}]: ${response.body}');
    throw Exception('Error al subir foto de perfil');
  }

  final body = jsonDecode(response.body);
  return body['secure_url'];
}


}


