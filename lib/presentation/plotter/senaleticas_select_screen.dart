import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'senaleticas_manager.dart';
import 'senaletica.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';



class SenaleticasSelectScreen extends StatefulWidget {
  const SenaleticasSelectScreen({super.key});

  @override
  State<SenaleticasSelectScreen> createState() =>
      _SenaleticasSelectScreenState();
}

class _SenaleticasSelectScreenState extends State<SenaleticasSelectScreen> {
  final manager = SenaleticasManager();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  final Map<String, TextEditingController> _cantidadCtrls = {};
  final Map<String, Senaletica> _allSenaleticasMap = {};

  // Contador reactivo
  final ValueNotifier<int> _contadorSeleccionados = ValueNotifier(0);

  @override
  void dispose() {
    _searchCtrl.dispose();
    for (final c in _cantidadCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ========= RECALCULAR SOLO EL CONTADOR ==========
  void _recalcularContador() {
    int total = 0;

    for (final entry in _cantidadCtrls.entries) {
      final val = int.tryParse(entry.value.text.trim()) ?? 0;
      if (val > 0) total++;
    }

    _contadorSeleccionados.value = total;
  }

  // ========================================================
  //                  SUBIR IMAGEN A CLOUDINARY
  // ========================================================
 Future<String?> _pickAndUploadImage() async {
  // ================= WEB =================
  if (kIsWeb) {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true, // 🔥 OBLIGATORIO EN WEB
    );

    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;

    if (file.bytes == null) return null;

    return await _uploadToCloudinary(
      bytes: file.bytes!,
      filename: file.name,
    );
  }

  // ================= MOBILE / DESKTOP =================
  File? file;

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result == null || result.files.isEmpty) return null;

    final path = result.files.single.path;
    if (path == null) return null;

    file = File(path);
  } else {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo),
            title: const Text('Galería'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Cámara'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
        ],
      ),
    );

    if (source == null) return null;

    final picked =
        await _picker.pickImage(source: source, imageQuality: 85);

    if (picked == null) return null;

    file = File(picked.path);
  }

  return await _uploadToCloudinary(file: file);
}



  Future<void> _actualizarImagen(Senaletica s) async {
    try {
      final url = await _pickAndUploadImage();
      if (url == null) return;

      await manager.updateSenaleticaImage(s.id, url);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Imagen actualizada correctamente')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar imagen: $e')),
      );
    }
  }

  Future<String?> _uploadToCloudinary({
  File? file,
  Uint8List? bytes,
  String? filename,
}) async {
  const cloudName = 'detliykh6';
  const uploadPreset = 'senaleticas';

  final url =
      Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");

  final request = http.MultipartRequest("POST", url)
    ..fields["upload_preset"] = uploadPreset
    ..fields["folder"] = "senaleticas";

  if (bytes != null) {
    // 🌐 WEB
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename ?? 'upload.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );
  } else if (file != null) {
    // 📱 ANDROID / DESKTOP
    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
        contentType: MediaType('image', 'jpeg'),
      ),
    );
  } else {
    throw Exception('No se proporcionó archivo para subir');
  }

  final response = await request.send();
  final body = await response.stream.bytesToString();

  if (response.statusCode == 200 || response.statusCode == 201) {
    final data = jsonDecode(body);
    return data["secure_url"];
  } else {
    debugPrint("🔥 Cloudinary error: $body");
    return null;
  }
}


  // ========================================================
  //      DIÁLOGO PARA AGREGAR NUEVA SEÑALÉTICA
  // ========================================================
  Future<void> _openAddDialog() async {
    final nombreCtrl = TextEditingController();
    String? imagenUrl;
    bool uploading = false;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            Future<void> pickAndUpload() async {
  try {
    setStateDialog(() => uploading = true);

    final url = await _pickAndUploadImage();
    if (url == null) return;

    imagenUrl = url;

    if (mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(content: Text('Imagen subida correctamente')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(this.context).showSnackBar(
      SnackBar(content: Text('Error al subir imagen: $e')),
    );
  } finally {
    setStateDialog(() => uploading = false);
  }
}

            Future<void> guardar() async {
              final nombre = nombreCtrl.text.trim();
              if (nombre.isEmpty) {
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text('El nombre es obligatorio'),
                  ),
                );
                return;
              }

              await manager.addSenaletica(
                Senaletica(
                  id: "temp",
                  nombre: nombre,
                  descripcion: null,
                  imagenUrl: imagenUrl,
                ),
              );

              if (mounted) {
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: Text('Señalética agregada'),
                  ),
                );
              }
            }

            return AlertDialog(
              title: const Text('Nueva señalética'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nombre',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: uploading ? null : pickAndUpload,
                        icon: uploading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.cloud_upload),
                        label: Text(
                          uploading ? 'Subiendo...' : 'Subir imagen',
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (imagenUrl != null)
                        const Icon(Icons.check_circle, color: Colors.green),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: guardar,
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ========================================================
  //      GUARDAR SELECCIÓN (AHORA FUNCIONA CORRECTAMENTE)
  // ========================================================
  void _guardarSeleccion() {
    final seleccion = <Map<String, dynamic>>[];

    for (final entry in _cantidadCtrls.entries) {
      final id = entry.key;
      final cantidad = int.tryParse(entry.value.text.trim()) ?? 0;

      if (cantidad > 0) {
        final s = _allSenaleticasMap[id]!;

        seleccion.add({
          'id': s.id,
          'nombre': s.nombre,
          'descripcion': s.descripcion,
          'imagenUrl': s.imagenUrl,
          'cantidad': cantidad,
        });
      }
    }

    Navigator.pop(context, seleccion);
  }

  // ========================================================
  //                         UI
  // ========================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar señalética'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Agregar señalética',
            onPressed: _openAddDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                labelText: 'Buscar',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),

          Expanded(
            child: StreamBuilder<List<Senaletica>>(
              stream: manager.streamAll(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final listOriginal = snapshot.data!;
                _allSenaleticasMap.clear();
                for (final s in listOriginal) {
                  _allSenaleticasMap[s.id] = s;
                  _cantidadCtrls.putIfAbsent(s.id, () => TextEditingController());
                }

                // FILTRADO SIN PERDER SELECCIONES
                final list = _searchQuery.isEmpty
                    ? listOriginal
                    : listOriginal.where((s) {
                        final nombre = s.nombre.toLowerCase();
                        final desc = (s.descripcion ?? '').toLowerCase();
                        return nombre.contains(_searchQuery) ||
                            desc.contains(_searchQuery);
                      }).toList();

                return ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (context, index) {
                    final s = list[index];
                    final ctrl = _cantidadCtrls[s.id]!;

                    return ListTile(
                      leading: s.imagenUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.network(
                                s.imagenUrl!,
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.image_not_supported, size: 40),

                      title: Text(s.nombre),
                      subtitle:
                          s.descripcion != null ? Text(s.descripcion!) : null,

                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.camera_alt, color: Colors.blue),
                            tooltip: "Actualizar imagen",
                            onPressed: () => _actualizarImagen(s),
                          ),

                          SizedBox(
                            width: 60,
                            child: TextFormField(
                              controller: ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => _recalcularContador(),
                              decoration:
                                  const InputDecoration(labelText: ''),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: _contadorSeleccionados,
                    builder: (_, value, __) {
                      return Text(
                        "Items seleccionados: $value",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _guardarSeleccion,
                      icon: const Icon(Icons.check),
                      label: const Text('Usar selección'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
