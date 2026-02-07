// lib/presentation/screens/nuevo_equipo_screen.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:inventario_app/managers/equipos_manager.dart';
import 'package:inventario_app/models/equipo.dart';

class NuevoEquipoScreen extends StatefulWidget {
  final Equipo? equipo; // null = crear, not null = editar

  const NuevoEquipoScreen({super.key, this.equipo});

  @override
  State<NuevoEquipoScreen> createState() => _NuevoEquipoScreenState();
}

class _NuevoEquipoScreenState extends State<NuevoEquipoScreen> {
  /// Lista fija de tipos
  static const List<String> _vehicleTypes = [
    'Sprinter',
    'Camioneta',
    'Retroexcavadora',
    'Camión Aljibe',
    'Camión Pluma',
    'Camión Tolva',
    'Camión 3/4 plano',
    'Camión 3/4 cerrado',
    'Grúa Telescópica',
    'Manlift',
    'Cama Baja',
    'Grúa sobre Camión',
    'Rampla',
    'Tracto Camión Pluma',
    'Tracto Camión',
    'Grúa Horquilla',
  ];

  final _formKey = GlobalKey<FormState>();

  final _tipoCtrl = TextEditingController();
  final _marcaCtrl = TextEditingController();
  final _modeloCtrl = TextEditingController();
  final _anioCtrl = TextEditingController();
  final _patenteCtrl = TextEditingController();
  final _seguroCtrl = TextEditingController();
  final _proveedorCtrl = TextEditingController();
  final _fotoUrlCtrl = TextEditingController();
  final _capacidadTonCtrl = TextEditingController();

  DateTime? _revisionTecnica;
  DateTime? _acreditacionFecha;
  DateTime? _acreditacionVencimiento;

  bool _operativa = true;
  bool _acreditada = false;

  String _estado = 'operativo';
  bool _saving = false;
  bool _uploadingImage = false;

  final _equiposManager = EquiposManager();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();

    final eq = widget.equipo;
    if (eq != null) {
      _tipoCtrl.text = eq.tipo;
      _marcaCtrl.text = eq.marca;
      _modeloCtrl.text = eq.modelo;
      _anioCtrl.text = eq.anio?.toString() ?? '';
      _patenteCtrl.text = eq.patente ?? '';
      _seguroCtrl.text = eq.seguro ?? '';
      _proveedorCtrl.text = eq.proveedor ?? '';
      _fotoUrlCtrl.text = eq.fotoUrl ?? '';
      _capacidadTonCtrl.text = eq.capacidadTon?.toString() ?? '';

      _revisionTecnica = eq.revisionTecnica;
      _acreditacionFecha = eq.acreditacionFecha;
      _acreditacionVencimiento = eq.acreditacionVencimiento;

      _operativa = eq.operativa;
      _acreditada = eq.acreditada;
      _estado = eq.estado;
    }
  }

  @override
  void dispose() {
    _tipoCtrl.dispose();
    _marcaCtrl.dispose();
    _modeloCtrl.dispose();
    _anioCtrl.dispose();
    _patenteCtrl.dispose();
    _seguroCtrl.dispose();
    _proveedorCtrl.dispose();
    _fotoUrlCtrl.dispose();
    _capacidadTonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    BuildContext context,
    DateTime? current,
    void Function(DateTime?) onSelected,
  ) async {
    final initialDate = current ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onSelected(picked);
  }

  Future<void> _seleccionarYSubirFoto() async {
    try {
      final XFile? picked =
          await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);

      if (picked == null) return;

      setState(() => _uploadingImage = true);

      final file = File(picked.path);
      final url = await _uploadToCloudinary(file);

      if (!mounted) return;

      if (url != null) {
        setState(() => _fotoUrlCtrl.text = url);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Foto subida correctamente")));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Error al subir la foto")));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) {
        setState(() => _uploadingImage = false);
      }
    }
  }

  Future<String?> _uploadToCloudinary(File file) async {
    const cloudName = 'detliykh6';
    const uploadPreset = 'fotoequipos';

    final uri =
        Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final resBody = await response.stream.bytesToString();

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(resBody) as Map<String, dynamic>;
      return data['secure_url'] as String?;
    }

    debugPrint("Cloudinary Error: ${response.statusCode} - $resBody");
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final capacidadTon = double.tryParse(_capacidadTonCtrl.text.trim());
    final anio = int.tryParse(_anioCtrl.text.trim());

    setState(() => _saving = true);

    try {
      if (widget.equipo == null) {
        // CREAR
        await _equiposManager.crearEquipo(
          tipo: _tipoCtrl.text.trim(),
          marca: _marcaCtrl.text.trim(),
          modelo: _modeloCtrl.text.trim(),
          anio: anio,
          patente: _patenteCtrl.text.trim().isEmpty
              ? null
              : _patenteCtrl.text.trim().toUpperCase(),
          seguro: _seguroCtrl.text.trim().isEmpty
              ? null
              : _seguroCtrl.text.trim(),
          revisionTecnica: _revisionTecnica,
          acreditacionFecha: _acreditacionFecha,
          acreditacionVencimiento: _acreditacionVencimiento,
          proveedor: _proveedorCtrl.text.trim().isEmpty
              ? null
              : _proveedorCtrl.text.trim(),
          estado: _estado,
          operativa: _operativa,
          acreditada: _acreditada,
          capacidadTon: capacidadTon,
          fotoUrl: _fotoUrlCtrl.text.trim().isEmpty
              ? null
              : _fotoUrlCtrl.text.trim(),
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Equipo creado correctamente")));

      } else {
        // EDITAR
        final updated = widget.equipo!.copyWith(
          tipo: _tipoCtrl.text.trim(),
          marca: _marcaCtrl.text.trim(),
          modelo: _modeloCtrl.text.trim(),
          anio: anio,
          patente: _patenteCtrl.text.trim().isEmpty
              ? null
              : _patenteCtrl.text.trim().toUpperCase(),
          seguro: _seguroCtrl.text.trim().isEmpty
              ? null
              : _seguroCtrl.text.trim(),
          revisionTecnica: _revisionTecnica,
          acreditacionFecha: _acreditacionFecha,
          acreditacionVencimiento: _acreditacionVencimiento,
          proveedor: _proveedorCtrl.text.trim().isEmpty
              ? null
              : _proveedorCtrl.text.trim(),
          estado: _estado,
          operativa: _operativa,
          acreditada: _acreditada,
          capacidadTon: capacidadTon,
          fotoUrl: _fotoUrlCtrl.text.trim().isEmpty
              ? null
              : _fotoUrlCtrl.text.trim(),
        );

        await _equiposManager.actualizarEquipo(updated);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Equipo actualizado correctamente")));
      }

      if (!mounted) return;
      Navigator.pop(context);

    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error al guardar: $e")));
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Seleccionar fecha';
    return "${dt.day.toString().padLeft(2, '0')}/"
        "${dt.month.toString().padLeft(2, '0')}/"
        "${dt.year}";
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.equipo != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? "Editar equipo" : "Nuevo equipo"),
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: _saving,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  /// TIPO (Dropdown)
                  DropdownButtonFormField<String>(
                    value: _tipoCtrl.text.isEmpty ? null : _tipoCtrl.text,
                    decoration:
                        const InputDecoration(labelText: "Tipo de equipo"),
                    items: _vehicleTypes
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    validator: (v) =>
                        v == null ? "El tipo es obligatorio" : null,
                    onChanged: (v) => setState(() => _tipoCtrl.text = v ?? ''),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _marcaCtrl,
                    decoration: const InputDecoration(labelText: "Marca"),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? "Obligatorio" : null,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _modeloCtrl,
                    decoration: const InputDecoration(labelText: "Modelo"),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? "Obligatorio" : null,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _anioCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Año"),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _patenteCtrl,
                    decoration: const InputDecoration(labelText: "Patente"),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _capacidadTonCtrl,
                    decoration:
                        const InputDecoration(labelText: "Capacidad (Ton)"),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _seguroCtrl,
                    decoration: const InputDecoration(labelText: "Seguro"),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _proveedorCtrl,
                    decoration: const InputDecoration(labelText: "Proveedor"),
                  ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    value: _estado,
                    decoration:
                        const InputDecoration(labelText: "Estado del equipo"),
                    items: const [
                      DropdownMenuItem(
                          value: 'operativo', child: Text("Operativo")),
                      DropdownMenuItem(
                          value: 'en_mantencion',
                          child: Text("En mantención")),
                      DropdownMenuItem(
                          value: 'fuera_servicio',
                          child: Text("Fuera de servicio")),
                    ],
                    onChanged: (v) => setState(() => _estado = v!),
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    title: const Text("Operativa"),
                    value: _operativa,
                    onChanged: (v) => setState(() => _operativa = v),
                  ),

                  SwitchListTile(
                    title: const Text("Acreditada"),
                    value: _acreditada,
                    onChanged: (v) => setState(() => _acreditada = v),
                  ),

                  ListTile(
                    title: const Text("Revisión técnica"),
                    subtitle: Text(_formatDate(_revisionTecnica)),
                    trailing: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _pickDate(
                        context,
                        _revisionTecnica,
                        (d) => setState(() => _revisionTecnica = d),
                      ),
                    ),
                  ),

                  ListTile(
                    title: const Text("Fecha de acreditación"),
                    subtitle: Text(_formatDate(_acreditacionFecha)),
                    trailing: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _pickDate(
                        context,
                        _acreditacionFecha,
                        (d) => setState(() => _acreditacionFecha = d),
                      ),
                    ),
                  ),

                  ListTile(
                    title: const Text("Venc. acreditación"),
                    subtitle: Text(_formatDate(_acreditacionVencimiento)),
                    trailing: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _pickDate(
                        context,
                        _acreditacionVencimiento,
                        (d) =>
                            setState(() => _acreditacionVencimiento = d),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (_fotoUrlCtrl.text.trim().isNotEmpty)
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            _fotoUrlCtrl.text.trim(),
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),

                  OutlinedButton.icon(
                    onPressed: _uploadingImage ? null : _seleccionarYSubirFoto,
                    icon: _uploadingImage
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload),
                    label: Text(_uploadingImage
                        ? "Subiendo foto..."
                        : "Subir foto"),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _guardar,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                          _saving ? "Guardando..." : "Guardar equipo"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
