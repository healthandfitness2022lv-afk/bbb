import 'dart:async';
import 'package:flutter/material.dart';
import 'package:inventario_app/models/checklist_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:signature/signature.dart';
import 'package:inventario_app/services/cloudinary_service.dart';
import 'package:inventario_app/utils/signature_utils.dart';
import 'package:inventario_app/utils/checklist_utils.dart';
import 'package:inventario_app/services/user_service.dart';
import 'package:image_picker/image_picker.dart';




class ChecklistFormScreen extends StatefulWidget {
  final ChecklistTemplate template;
  final String vehiculo; // nuevo
  

  const ChecklistFormScreen({
    super.key,
    required this.template,
    required this.vehiculo,
  });

  @override
  State<ChecklistFormScreen> createState() => _ChecklistFormScreenState();
}


class _ChecklistFormScreenState extends State<ChecklistFormScreen> {
  // Mapa para observaciones por pregunta
  final Map<String, String> _observations = {};
  // 📸 Fotos asociadas a observaciones (por pregunta)
final Map<String, List<String>> _observationPhotos = {};

// 📂 Fotos generales por sección
final Map<int, List<String>> _sectionPhotos = {};


  /// Puntos de daños por vista del vehículo
  /// Claves: 'front', 'back', 'left', 'right'
  final Map<String, List<DamagePoint>> _damagePoints = {
    'front': [],
    'back': [],
    'left': [],
    'right': [],
  };

  bool _hasDents = false;
  final Map<int, String> _textAnswers = {};


  /// Vista seleccionada actualmente para marcar abolladuras
  String _selectedSide = 'front';

  final Map<String, String> _sideLabels = const {
    'front': 'Frente',
    'back': 'Trasero',
    'left': 'Izquierda',
    'right': 'Derecha',
  };

  final Map<String, String> _sideAssets = const {
    'front': 'assets/camioneta/frente.jpg',
    'back': 'assets/camioneta/trasero.jpg',
    'left': 'assets/camioneta/izquierda.jpg',
    'right': 'assets/camioneta/derecha.jpg',
  };

  /// Firma del operador
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
    exportBackgroundColor: Colors.transparent, // sin fondo
  );

  bool _saving = false;
  final ScrollController _scrollController = ScrollController();
  final Set<int> _completedSections = {};
  bool _useSavedSignature = false;
  bool _showSignaturePad = false;
  int? _openSectionIndex;
  int? _currentMileage;



  // Datos del operador para mostrar y para la firma
  String? _operadorNombre;
  String? _operadorRut;
  String? _savedSignatureUrl;


  @override
void initState() {
  super.initState();
  _loadOperadorInfo();
  _loadSavedSignature();
}


  Future<void> _loadSavedSignature() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;

  final snap = await FirebaseFirestore.instance
      .collection("users")
      .doc(uid)
      .get();

  final url = snap.data()?["signature"]?["url"];

  if (url != null && url.toString().isNotEmpty && mounted) {
    setState(() {
      _savedSignatureUrl = url.toString();
    });
  }
}


Future<String> _pickAndUploadImage({
  String folder = 'checklists',
}) async {
  final picker = ImagePicker();

  final file = await picker.pickImage(
    source: ImageSource.camera,
    imageQuality: 75,
  );

  if (file == null) {
    throw Exception("No se seleccionó imagen");
  }

  final bytes = await file.readAsBytes();

  final url = await CloudinaryService.uploadImageBytes(
    bytes,
    folder: folder,
  );

  if (url == null || url.isEmpty) {
    throw Exception("Error al subir imagen");
  }

  return url;
}



Future<void> _loadOperadorInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    Map<String, dynamic>? operador;

    try {
      // Buscar por uidAuth
      final q = await FirebaseFirestore.instance
          .collection('operadores')
          .where('uidAuth', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (q.docs.isNotEmpty) {
        operador = q.docs.first.data();
      }

      // Fallback: buscar por email
      if (operador == null && user.email != null) {
        final q2 = await FirebaseFirestore.instance
            .collection('operadores')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();
        if (q2.docs.isNotEmpty) {
          operador = q2.docs.first.data();
        }
      }

      if (operador != null && mounted) {
        final op = operador; // non-null local
        setState(() {
          _operadorNombre = (op['nombreCompleto'] ??
                  op['nombre'] ??
                  user.displayName ??
                  user.email ??
                  '') as String;
          _operadorRut = (op['rut'] ?? '') as String;
        });
      }
    } catch (e) {
      // ignore: avoid_print
      print('Error cargando datos de operador en ChecklistForm: $e');
    }
  }

  @override
void dispose() {
  _scrollController.dispose(); // 👈 AGREGA ESTO
  _signatureController.dispose();
  super.dispose();
}


  @override
  Widget build(BuildContext context) {
    final template = widget.template;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(template.name),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Text(
              'Vehículo: ${widget.vehiculo}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Expanded(
  child: ListView(
    controller: _scrollController, // 👈 AQUÍ
    padding: const EdgeInsets.all(12),
    children: [
       _buildExpandableSections(template),

// ======================================================
// 🚗 KILOMETRAJE ACTUAL DEL VEHÍCULO
// ======================================================
Card(
  margin: const EdgeInsets.only(bottom: 16),
  elevation: 2,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  child: Padding(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Kilometraje actual del vehículo",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "Este dato es obligatorio para control y mantenimiento preventivo.",
          style: TextStyle(fontSize: 12),
        ),
        const SizedBox(height: 10),
        TextField(
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: "Ej: 123456",
            prefixIcon: Icon(Icons.speed),
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            _currentMileage =
                int.tryParse(value.replaceAll('.', '').trim());
          },
        ),
      ],
    ),
  ),
),



                // ======================================================
// PREGUNTAS TEXTUALES ADICIONALES (template.textQuestions)
// ======================================================
if (template.textQuestions.isNotEmpty) ...[
  const SizedBox(height: 16),
  const Text(
    "Preguntas adicionales",
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
    ),
  ),
  const SizedBox(height: 8),

  ...template.textQuestions.asMap().entries.map((entry) {
    final index = entry.key;
    final text = entry.value;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: "Respuesta...",
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                _textAnswers[index] = value.trim();
              },
            ),
          ],
        ),
      ),
    );
  }).toList(),
],


                // Card de daños de carrocería
                _buildVehicleDamageCard(context),

                const SizedBox(height: 12),

                // Card de firma
                _buildSignatureCard(context),

                // Botón Guardar al final
                const SizedBox(height: 16),
                Center(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _saving ? null : _onSubmit,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      _saving ? 'Guardando...' : 'Enviar checklist para revisión',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _checkAndAdvanceSection(FormSection section) {
  final index = widget.template.sections.indexOf(section);

  // ya procesada
  if (_completedSections.contains(index)) return;
  // aún no válida
  if (!_sectionIsValid(section)) return;
  // sección completa
  _onSectionCompleted(index, widget.template.sections.length);
}


void _onSectionCompleted(int index, int totalSections) {
  setState(() {
    _completedSections.add(index);

    // 👉 Si hay una sección siguiente, ábrela
    if (index + 1 < totalSections) {
      _openSectionIndex = index + 1;
    } else {
      // 👉 Última sección: cerrar todas
      _openSectionIndex = null;
    }
  });
}


Widget _buildExpandableSections(ChecklistTemplate template) {
  return ExpansionPanelList(
    expandedHeaderPadding: EdgeInsets.zero,
    expansionCallback: (index, isExpanded) {
      setState(() {
        _openSectionIndex = index; // 👈 abre esta y cierra las demás
      });
    },
    children: List.generate(template.sections.length, (index) {
      final section = template.sections[index];
      final isOpen = _openSectionIndex == index;
      final isCompleted = _completedSections.contains(index);

      return ExpansionPanel(
        isExpanded: isOpen,
        canTapOnHeader: true,
        headerBuilder: (context, _) {
  return ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    leading: Icon(
      isCompleted ? Icons.check_circle : Icons.list_alt,
      color: isCompleted ? Colors.green : Colors.blueGrey,
    ),

    title: Row(
      children: [
        // TÍTULO
        Expanded(
          child: Text(
            section.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        // ESTADO (inline, no abajo)
        Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: isCompleted
                ? Colors.green.withOpacity(0.12)
                : Colors.orange.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCompleted ? Colors.green : Colors.orange,
            ),
          ),
          child: Text(
            isCompleted ? "Completada" : "Pendiente",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isCompleted ? Colors.green : Colors.orange,
            ),
          ),
        ),

        // BOTÓN CÁMARA (compacto)
        IconButton(
          icon: const Icon(Icons.camera_alt, size: 20),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () async {
            try {
              final url = await _pickAndUploadImage();
              setState(() {
                _sectionPhotos.putIfAbsent(index, () => []);
                _sectionPhotos[index]!.add(url);
              });
            } catch (_) {}
          },
        ),
      ],
    ),
  );
  
},

        body: Padding(
          padding: const EdgeInsets.all(12),
          child: _buildSectionContent(section),
        ),
      );
    }),
  );
}


  Widget _buildSectionContent(section) {
  final goodBadQuestions = section.questions
      .where((q) => q.type == QuestionType.goodBad)
      .toList();

  final otherQuestions = section.questions
      .where((q) => q.type != QuestionType.goodBad)
      .toList();

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (goodBadQuestions.isNotEmpty)
        _buildGoodBadTable(goodBadQuestions, section),
      if (goodBadQuestions.isNotEmpty && otherQuestions.isNotEmpty)
        const SizedBox(height: 12),


      ...otherQuestions.map((q) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _buildQuestionWidget(q),
        );
      }).toList(),
    ],
  );
}

bool _sectionIsValid(section) {
  for (final q in section.questions) {
    if (q.type == QuestionType.goodBad && q.answer == null) {
      return false;
    }
  }
  return true;
}
  /// Tabla: Ítem | Bueno | Malo | N/A | Obs
  Widget _buildGoodBadTable(
  List<FormQuestion> questions,
  section,
)
 {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 12,
        headingRowHeight: 36,
        dataRowMinHeight: 40,
        dataRowMaxHeight: 70,
        columns: const [
          DataColumn(label: Text('Ítem')),
          DataColumn(label: Text('Bueno')),
          DataColumn(label: Text('Malo')),
          DataColumn(label: Text('Obs')),
        ],
        rows: questions.map((q) {
          final answer = q.answer as String?;
          final obsText = _observations[q.id];
          final isCritical = (q as dynamic).critical == true;

          return DataRow(
            cells: [
              DataCell(
                SizedBox(
                  width: 140,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (isCritical)
                        const Text(
                          'CRÍTICO',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              DataCell(
                Center(
                  child: Radio<String>(
                    value: 'bueno',
                    groupValue: answer,
                    onChanged: (value) {
  setState(() {
    q.answer = value;
  });

  _checkAndAdvanceSection(section);
},

                  ),
                ),
              ),
              DataCell(
                Center(
                  child: Radio<String>(
                    value: 'malo',
                    groupValue: answer,
                    onChanged: (value) {
  setState(() {
    q.answer = value;
  });

  _checkAndAdvanceSection(section);
},

                  ),
                ),
              ),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Agregar observación',
                      icon: Icon(
                        _observations[q.id]?.isNotEmpty == true
                            ? Icons.sticky_note_2
                            : Icons.sticky_note_2_outlined,
                        size: 20,
                      ),
                      onPressed: () => _editObservation(q),
                    ),
                    if (obsText != null && obsText.trim().isNotEmpty)
                      Expanded(
                        child: Text(
                          obsText.length > 18
                              ? '${obsText.substring(0, 18)}…'
                              : obsText,
                          style: const TextStyle(
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuestionHeader(FormQuestion q) {
    final isCritical = (q as dynamic).critical == true; // para otros tipos
    final obsText = _observations[q.id];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Label
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                q.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (obsText != null && obsText.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2.0),
                  child: Text(
                    'Obs: ${obsText.length > 40 ? obsText.substring(0, 40) + '…' : obsText}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(width: 6),

        // Chip CRÍTICO
        if (isCritical)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.red),
            ),
            child: const Text(
              'CRÍTICO',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
          ),

        // Botón observaciones
        IconButton(
          tooltip: 'Agregar observación',
          icon: Icon(
            _observations[q.id]?.isNotEmpty == true
                ? Icons.sticky_note_2
                : Icons.sticky_note_2_outlined,
          ),
          onPressed: () => _editObservation(q),
        ),
      ],
    );
  }

  Widget _buildQuestionWidget(FormQuestion q) {
    switch (q.type) {
      // Para goodBad ahora usamos la tabla -> aquí solo dejamos otros tipos
      case QuestionType.goodBad:
        // fallback simple si se llegara a usar fuera de la tabla
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildQuestionHeader(q),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('Bueno'),
                    value: 'bueno',
                    groupValue: q.answer as String?,
                    onChanged: (value) {
                      setState(() => q.answer = value);
                    },
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    title: const Text('Malo'),
                    value: 'malo',
                    groupValue: q.answer as String?,
                    onChanged: (value) {
                      setState(() => q.answer = value);
                    },
                  ),
                ),
              ],
            ),
          ],
        );

      case QuestionType.text:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildQuestionHeader(q),
            const SizedBox(height: 4),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Escribe aquí…',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: (value) => q.answer = value,
            ),
          ],
        );

      case QuestionType.number:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildQuestionHeader(q),
            const SizedBox(height: 4),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Ingresa un número…',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) =>
                  q.answer = int.tryParse(value.replaceAll(' ', '')),
            ),
          ],
        );
    }
  }

  Future<void> _editObservation(FormQuestion q) async {
    final controller = TextEditingController(text: _observations[q.id] ?? '');

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Observación - ${q.label}'),
          content: Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    TextField(
      controller: controller,
      maxLines: 4,
      decoration: const InputDecoration(
        hintText: 'Escribe la observación aquí…',
        border: OutlineInputBorder(),
      ),
    ),

    const SizedBox(height: 12),

    Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ...( _observationPhotos[q.id] ?? [] ).map((url) {
            return Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    url,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: -6,
                  right: -6,
                  child: IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _observationPhotos[q.id]?.remove(url);
                      });
                    },
                  ),
                ),
              ],
            );
          }),

          // ➕ botón agregar foto
          InkWell(
            onTap: () async {
              try {
                final url = await _pickAndUploadImage();
                setState(() {
                  _observationPhotos.putIfAbsent(q.id, () => []);
                  _observationPhotos[q.id]!.add(url);
                });
              } catch (_) {}
            },
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.camera_alt),
            ),
          ),
        ],
      ),
    ),
  ],
),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), // cancelar
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      setState(() {
        _observations[q.id] = result;
      });
    }
  }

  /// Card con la inspección visual de daños en el vehículo
  Widget _buildVehicleDamageCard(BuildContext context) {
    final theme = Theme.of(context);
    final sideOrder = ['front', 'back', 'left', 'right'];
    final isSelected = sideOrder.map((k) => k == _selectedSide).toList();

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [          
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'El vehículo presenta abolladuras o daños visibles?',
                style: TextStyle(fontSize: 14),
              ),
              value: _hasDents,
              onChanged: (val) {
                setState(() {
                  _hasDents = val;
                });
              },
            ),
            const SizedBox(height: 4),
            if (!_hasDents)
              Text(
                'Si no se marcan daños, se asume que el vehículo no presenta abolladuras visibles.',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
            if (_hasDents) ...[
              const SizedBox(height: 8),
              Center(
                child: ToggleButtons(
                  isSelected: isSelected,
                  onPressed: (index) {
                    final side = sideOrder[index];
                    setState(() {
                      _selectedSide = side;
                    });
                  },
                  borderRadius: BorderRadius.circular(20),
                  constraints: const BoxConstraints(
                    minHeight: 36,
                    minWidth: 72,
                  ),
                  children: sideOrder
                      .map(
                        (k) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            _sideLabels[k]!,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 230,
                child: RealVehicleDamageView(
                  imageAsset: _sideAssets[_selectedSide]!,
                  points: _damagePoints[_selectedSide]!,
                  onChanged: (pts) {
                    setState(() {
                      _damagePoints[_selectedSide] = pts;
                    });
                  },
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _damagePoints[_selectedSide] = [];
                    });
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Borrar abolladuras de esta vista'),
                ),
              ),
              Text(
                'Toca sobre la imagen para agregar puntos en las zonas dañadas.',
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSignatureCard(BuildContext context) {
  final nombre = _operadorNombre ?? 'Nombre operador no disponible';
  final rut =
      (_operadorRut ?? '').isEmpty ? 'RUT no disponible' : _operadorRut!;

  return Card(
    elevation: 3,
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.border_color_outlined, size: 18),
              SizedBox(width: 6),
              Text(
                'FIRMA DEL OPERADOR',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ===============================
          // BOTONES (SIEMPRE VISIBLES)
          // ===============================
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.check),
                label: const Text("Usar firma guardada"),
                onPressed: _savedSignatureUrl == null
                    ? null
                    : () {
                        setState(() {
                          _useSavedSignature = true;
                          _showSignaturePad = false;
                        });
                      },
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.edit),
                label: const Text("Firmar nuevamente"),
                onPressed: () {
                  setState(() {
                    _useSavedSignature = false;
                    _showSignaturePad = true;
                  });
                },
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ===============================
          // FIRMA GUARDADA
          // ===============================
          if (_useSavedSignature && _savedSignatureUrl != null)
            Center(
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _savedSignatureUrl!,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),

          // ===============================
          // PANEL DE FIRMA (SOLO SI APRIETA FIRMAR)
          // ===============================
          if (_showSignaturePad)
            Column(
              children: [
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Signature(
                      controller: _signatureController,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _signatureController.clear,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Limpiar firma'),
                  ),
                ),

                const SizedBox(height: 12),

                // Nombre y RUT
                Center(
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 40),
                        height: 1.5,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        nombre,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        rut,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}


Future<void> _onSubmit() async {
  if (_saving) return;

  setState(() {
    _saving = true;
  });

  // ===============================
// 🔒 VALIDAR QUE TODAS LAS GOOD/BAD ESTÉN RESPONDIDAS
// ===============================
final validation = validateChecklist(widget.template);

if (validation.missingCount > 0) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 5),
      content: Text(
        'Faltan ${validation.missingCount} ítems por responder:\n'
        '${validation.missingItems.take(5).join("\n")}'
        '${validation.missingCount > 5 ? '\n...y más' : ''}',
      ),
    ),
  );

  setState(() => _saving = false);
  return;
}



  try {
    final template = widget.template;

    final answers = <String, dynamic>{};
    final observationsToSave = <String, String>{};

    // ========================================
    // RESPUESTAS TEXTUALES
    // ========================================
    final textualAnswers = <String, dynamic>{};

    if (template.textQuestions.isNotEmpty) {
      for (int i = 0; i < template.textQuestions.length; i++) {
        textualAnswers["text_$i"] = _textAnswers[i] ?? "";
      }
    }

    // ========================================
    // RESPUESTAS Y OBSERVACIONES
    // ========================================
    for (final section in template.sections) {
      for (final q in section.questions) {
        answers[q.id] = q.answer;

        final obs = _observations[q.id];
        if (obs != null && obs.trim().isNotEmpty) {
          observationsToSave[q.id] = obs.trim();
        }
      }
    }

    // ===============================
// 🚗 VALIDAR KILOMETRAJE
// ===============================
if (_currentMileage == null || _currentMileage! <= 0) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      backgroundColor: Colors.red,
      content: Text(
        'Debes ingresar el kilometraje actual del vehículo',
      ),
    ),
  );

  setState(() => _saving = false);
  return;
}


    // ========================================
    // 🔥 CALCULAR ESTADO FINAL DEL VEHÍCULO
    // ========================================

    final estadoFinal = evaluateChecklistState(
  template: template,
  observations: _observations,
);


// ========================================
// FIRMA: GUARDADA O NUEVA (OBLIGATORIO)
// ========================================
String? signatureUrl;

if (_useSavedSignature && _savedSignatureUrl != null) {
  signatureUrl = _savedSignatureUrl;
} else {
  final rawPng = await _signatureController.toPngBytes();
  if (rawPng == null || rawPng.isEmpty) {
    throw "Debes firmar o usar la firma guardada";
  }

  final finalPng = await SignatureUtils.exportFinalSignature(
    signatureBytes: rawPng,
    nombre: _operadorNombre ??
        FirebaseAuth.instance.currentUser?.displayName ??
        FirebaseAuth.instance.currentUser?.email ??
        'Operador',
    rut: _operadorRut ?? '',
  );

  signatureUrl =
      await CloudinaryService.uploadSignatureBytes(finalPng!);

  // 🔁 Guardar firma reutilizable
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid != null) {
    await UserService.saveSignatureForUser(
      uid: uid,
      signatureUrl: signatureUrl!,
    );
  }
}

// 🔒 VALIDACIÓN FINAL (CRÍTICA)
if (signatureUrl == null || signatureUrl.isEmpty) {
  throw "Firma del operador no registrada correctamente";
}

    final damageToSave = serializeDamagePoints(
  _damagePoints,
  _hasDents,
);

final sectionPhotosToSave = <String, List<String>>{};
_sectionPhotos.forEach((index, urls) {
  sectionPhotosToSave[index.toString()] = urls;
});



    // ========================================
    // GUARDAR CHECKLIST PRINCIPAL
    // ========================================
    final docChecklist = await FirebaseFirestore.instance
        .collection('checklists')
        .add({
      'templateId': template.id,
      'templateName': template.name,
      'answers': answers,
      'textualAnswers': textualAnswers,
      'observations': observationsToSave,
      'hasDents': _hasDents,
      'damagePoints': _hasDents ? damageToSave : {},
      'patente': widget.vehiculo,
      'userId': FirebaseAuth.instance.currentUser?.uid,
      'userEmail': FirebaseAuth.instance.currentUser?.email,
      'createdAt': FieldValue.serverTimestamp(),
      'signatureUrl': signatureUrl,
      'operadorNombre': _operadorNombre, // 👈 ESTA LÍNEA
      'operadorRut': _operadorRut,       // (opcional, recomendado)
      //🔥 AGREGAMOS EL ESTADO FINAL
      'estadoFinal': estadoFinal,
      'kilometraje': _currentMileage,

    });

// 🚗 ACTUALIZAR ÚLTIMO KILOMETRAJE DEL VEHÍCULO
// ========================================
await FirebaseFirestore.instance
    .collection('vehiculos')
    .doc(widget.vehiculo)
    .set({
  'ultimoKilometraje': _currentMileage,
  'ultimaActualizacion': FieldValue.serverTimestamp(),
}, SetOptions(merge: true));


    // ========================================
// 🔔 CREATE NOTIFICATION FOR SUPERVISOR
// ========================================


final operador = FirebaseAuth.instance.currentUser;

await FirebaseFirestore.instance.collection("notifications").add({
  "checklistId": docChecklist.id,
  // 🔑 DESTINATARIO CLARO
  "targetRole": "supervisor",
  "targetUid": null, // 👈 por ahora (si luego asignas supervisor específico)
  // 📌 CONTEXTO
  "operadorUid": operador?.uid,
  "operadorNombre": _operadorNombre,
  "vehiculo": widget.vehiculo,
  // 🔔 NOTIFICACIÓN
  "tipo": "checklist_pendiente",
  "estado": "pendiente_supervisor",
  // 👁️ + 🔔
  "read": false,      // 🔥 badge ON
  "visible": true,    // 🔥 visible en lista
  "fecha": FieldValue.serverTimestamp(),
  'sectionPhotos': sectionPhotosToSave,
  'observationPhotos': _observationPhotos,

});




    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Checklist enviado — Estado: $estadoFinal'),
      ),
    );

    Navigator.pop(context);
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  } finally {
    if (mounted) {
      setState(() {
        _saving = false;
      });
    }
  }
  final sectionPhotosToSave = <String, List<String>>{};
_sectionPhotos.forEach((index, urls) {
  sectionPhotosToSave[index.toString()] = urls;
});
}
}