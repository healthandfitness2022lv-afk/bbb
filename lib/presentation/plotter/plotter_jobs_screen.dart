import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'senaleticas_manager.dart';
import 'plotter_jobs_manager.dart';
import 'plotter_job.dart';
import 'senaleticas_select_screen.dart';

class PlotterJobsScreen extends StatefulWidget {
  final PlotterJob? job; // ← nuevo parámetro opcional (modo edición)
  const PlotterJobsScreen({super.key, this.job});


  @override
  State<PlotterJobsScreen> createState() => _PlotterJobsScreenState();
}

class _PlotterJobsScreenState extends State<PlotterJobsScreen> {
  final _manager = PlotterJobsManager();

  final _departamentoCtrl = TextEditingController();
  final _solicitanteCtrl = TextEditingController();
  final _jefeDeptoCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();

  bool _aprobadoAdminContrato = false;
  bool _aprobadoJefeAdministrativo = false;

  bool _saving = false;
  bool _uploadingImage = false;
  String? _solicitudFotoUrl;
  File? _solicitudFotoFile; // ← archivo sin subir aún


  final ImagePicker _picker = ImagePicker();

  final List<PlotterJobItem> _items = [];

  // 👉 Nueva: fecha seleccionable
  DateTime _fecha = DateTime.now();

  @override
void initState() {
  super.initState();

  if (widget.job != null) {
    final j = widget.job!;

    _fecha = j.fecha;
    _departamentoCtrl.text = j.departamento;
    _solicitanteCtrl.text = j.solicitante;
    _jefeDeptoCtrl.text = j.jefeDepartamento;
    _obsCtrl.text = "";
    _aprobadoAdminContrato = j.aprobadoAdminContrato;
    _aprobadoJefeAdministrativo = j.aprobadoJefeAdministrativo;
    _solicitudFotoUrl = j.solicitudFotoUrl;

    // ❗ CLONAR la lista (deep copy) para no modificar la original
    _items.clear();
    _items.addAll(
  j.items.map((e) => PlotterJobItem(
    senaleticaId: e.senaleticaId,
    nombre: e.nombre,
    cantidad: e.cantidad,
    anchoCm: e.anchoCm,
    altoCm: e.altoCm,
    tipo: e.tipo,
  )),
);
  }
}



  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  Future<void> _seleccionarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _fecha = picked;
      });
    }
  }

  Future<void> _subirFotoSolicitud() async {
  showModalBottomSheet(
    context: context,
    builder: (_) {
      return SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text("Tomar foto"),
              onTap: () async {
                Navigator.pop(context);
                await _pickSolicitudPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text("Galería"),
              onTap: () async {
                Navigator.pop(context);
                await _pickSolicitudPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      );
    },
  );
}

Future<void> _pickSolicitudPhoto(ImageSource source) async {
  try {
    final XFile? picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() {
      _solicitudFotoFile = File(picked.path);
      _solicitudFotoUrl = null; // Si se reemplaza, ocultamos la antigua
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Foto seleccionada')),
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error al seleccionar foto: $e')),
    );
  }
}


  /// Cloudinary: preset `solicitudes`, cloud_name `detliykh6`
  Future<String?> _uploadToCloudinary(File file) async {
    const cloudName = 'detliykh6';
    const uploadPreset = 'solicitudes';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final resBody = await response.stream.bytesToString();

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(resBody) as Map<String, dynamic>;
      return data['secure_url'] as String?;
    } else {
      debugPrint('Cloudinary error: ${response.statusCode} - $resBody');
      return null;
    }
  }

 Future<void> _agregarSenaletica() async {
  final result = await Navigator.push<List<Map<String, dynamic>>?>(
    context,
    MaterialPageRoute(
      builder: (_) => const SenaleticasSelectScreen(),
    ),
  );

  if (result == null || result.isEmpty) return;

  final nuevosItems = <PlotterJobItem>[];

  for (final item in result) {
    final cantidad = item['cantidad'] as int;
    final id = item['id'] as String;

    final s = await SenaleticasManager().getSenaleticaById(id);

    final configured = await _configurarItem(
      senaleticaId: s.id,
      nombre: s.nombre,
      cantidad: cantidad,
    );

    if (configured != null) {
      nuevosItems.add(configured);
    }
  }

  if (nuevosItems.isNotEmpty) {
    setState(() {
      _items.addAll(nuevosItems);
    });
  }
}




Future<String?> _loadRealImage(String id) async {
  final s = await SenaleticasManager().getSenaleticaById(id);
  return s.imagenUrl;
}




  Future<void> _guardar() async {
  setState(() => _saving = true);

  try {
    final user = FirebaseAuth.instance.currentUser;
    final createdBy = user?.email ?? 'desconocido';
    final now = DateTime.now();

    // 1) Subir la foto solo ahora si existe
    String? fotoUrlFinal;
    if (_solicitudFotoFile != null) {
      fotoUrlFinal = await _uploadToCloudinary(_solicitudFotoFile!);
      if (fotoUrlFinal == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al subir la foto de solicitud'),
          ),
        );
        setState(() => _saving = false);
        return;
      }
    }

    String? finalPhoto = fotoUrlFinal ?? _solicitudFotoUrl;

// CREAR
if (widget.job == null) {
  final newJob = PlotterJob(
    id: '',
    fecha: _fecha,
    departamento: _departamentoCtrl.text.trim(),
    solicitante: _solicitanteCtrl.text.trim(),
    jefeDepartamento: _jefeDeptoCtrl.text.trim(),
    aprobadoAdminContrato: _aprobadoAdminContrato,
    aprobadoJefeAdministrativo: _aprobadoJefeAdministrativo,
    solicitudFotoUrl: finalPhoto,
    items: List.from(_items),
    createdBy: createdBy,
    createdAt: now,
  );

  await _manager.addJob(newJob);
} 
// EDITAR
else {
  final updated = widget.job!.copyWith(
    fecha: _fecha,
    departamento: _departamentoCtrl.text.trim(),
    solicitante: _solicitanteCtrl.text.trim(),
    jefeDepartamento: _jefeDeptoCtrl.text.trim(),
    aprobadoAdminContrato: _aprobadoAdminContrato,
    aprobadoJefeAdministrativo: _aprobadoJefeAdministrativo,
    solicitudFotoUrl: finalPhoto,
    items: List.from(_items),
  );

  await _manager.updateJob(updated);
}


    // 4) Resetear formulario
    _departamentoCtrl.clear();
    _solicitanteCtrl.clear();
    _jefeDeptoCtrl.clear();
    _obsCtrl.clear();
    _aprobadoAdminContrato = false;
    _aprobadoJefeAdministrativo = false;
    _solicitudFotoFile = null;
    _items.clear();

    if (!mounted) return;

    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Solicitud registrada')),
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error al guardar: $e')),
    );
  } finally {
    if (mounted) setState(() => _saving = false);
  }
}

Future<PlotterJobItem?> _configurarItem({
  required String senaleticaId,
  required String nombre,
  required int cantidad,
}) async {
  final anchoCtrl = TextEditingController();
  final altoCtrl = TextEditingController();
  String tipo = 'señaletica';

  return showDialog<PlotterJobItem>(
    context: context,
    builder: (_) {
      return AlertDialog(
        title: const Text('Configuración de impresión'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            TextField(
              controller: anchoCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Ancho (cm)',
              ),
            ),
            TextField(
              controller: altoCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Alto (cm)',
              ),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: tipo,
              items: const [
                DropdownMenuItem(value: 'gigantografia', child: Text('Gigantografía')),
                DropdownMenuItem(value: 'señaletica', child: Text('Señalética')),
                DropdownMenuItem(value: 'sticker', child: Text('Sticker')),
                DropdownMenuItem(value: 'tarjeta', child: Text('Tarjeta')),
              ],
              onChanged: (v) => tipo = v!,
              decoration: const InputDecoration(labelText: 'Tipo'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final ancho = double.tryParse(anchoCtrl.text);
              final alto = double.tryParse(altoCtrl.text);

              if (ancho == null || alto == null || ancho <= 0 || alto <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Medidas inválidas')),
                );
                return;
              }

              Navigator.pop(
                context,
                PlotterJobItem(
                  senaleticaId: senaleticaId,
                  nombre: nombre,
                  cantidad: cantidad,
                  anchoCm: ancho,
                  altoCm: alto,
                  tipo: tipo,
                ),
              );
            },
            child: const Text('Aceptar'),
          ),
        ],
      );
    },
  );
}



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro interno Plotter'),
      ),
      // 👉 Ahora TODO es un ListView scrolleable
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: [
          // FECHA
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Fecha de solicitud'),
            subtitle: Text(_formatDate(_fecha)),
            trailing: IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: _seleccionarFecha,
            ),
          ),
          const SizedBox(height: 8),

          // FORM
          TextField(
            controller: _departamentoCtrl,
            decoration: const InputDecoration(
              labelText: 'Departamento',
              hintText: 'Ej: Operaciones, Prevención, Taller, etc.',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _solicitanteCtrl,
            decoration: const InputDecoration(
              labelText: 'Solicitante',
              hintText: 'Quién pide la señalética',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _jefeDeptoCtrl,
            decoration: const InputDecoration(
              labelText: 'Jefe de departamento',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Aprobado administrador de contrato'),
            value: _aprobadoAdminContrato,
            onChanged: (v) {
              setState(() => _aprobadoAdminContrato = v);
            },
          ),
          SwitchListTile(
            title: const Text('Aprobado jefe administrativo'),
            value: _aprobadoJefeAdministrativo,
            onChanged: (v) {
              setState(() => _aprobadoJefeAdministrativo = v);
            },
          ),
          const SizedBox(height: 8),

          Row(
  children: [
    ElevatedButton.icon(
      onPressed: _uploadingImage ? null : _subirFotoSolicitud,
      icon: _uploadingImage
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.cloud_upload),
      label: Text(
          _uploadingImage ? 'Subiendo...' : 'Subir foto de solicitud'),
    ),
    const SizedBox(width: 12),
    if (_solicitudFotoUrl != null)
      const Icon(
        Icons.check_circle,
        color: Colors.green,
      ),
  ],
),


          const SizedBox(height: 8),
          TextField(
            controller: _obsCtrl,
            decoration: const InputDecoration(
              labelText: 'Observaciones',
            ),
            maxLines: 2,
          ),

          const SizedBox(height: 8),

          // Señaléticas añadidas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Señaléticas agregadas',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              TextButton.icon(
                onPressed: _agregarSenaletica,
                icon: const Icon(Icons.add),
                label: const Text('Agregar'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (_items.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'No hay señaleticas agregadas',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            Column(
              children: _items.map((item) {
                return Card(
                  child: ListTile(
  onTap: () async {
    final edited = await _configurarItem(
      senaleticaId: item.senaleticaId,
      nombre: item.nombre,
      cantidad: item.cantidad,
    );

    if (edited != null) {
      setState(() {
        final index = _items.indexOf(item);
        _items[index] = edited;
      });
    }
  },

  leading: FutureBuilder<String?>(
    future: _loadRealImage(item.senaleticaId),
    builder: (context, snap) {
      final img = snap.data;

      if (img == null) {
        return Container(
          width: 40,
          height: 40,
          color: Colors.grey.shade300,
          child: const Icon(Icons.image_not_supported),
        );
      }

      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image.network(
          img,
          width: 40,
          height: 40,
          fit: BoxFit.cover,
        ),
      );
    },
  ),

  title: Text(item.nombre),

  subtitle: Text(
    'Cantidad: ${item.cantidad} · '
    '${item.anchoCm}×${item.altoCm} cm · '
    '${item.tipo}',
  ),

  trailing: IconButton(
    icon: const Icon(Icons.delete, color: Colors.red),
    onPressed: () {
      setState(() {
        _items.remove(item);
      });
    },
  ),
),
                );
              }).toList(),
            ),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _guardar,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(_saving ? 'Guardando...' : 'Guardar registro'),
            ),
          ),
        ],
      ),
    );
  }
}