import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:inventario_app/models/checklist_models.dart';

class CreateChecklistTemplateScreen extends StatefulWidget {
  final ChecklistTemplate? initialTemplate; // null = nueva, no null = editar

  const CreateChecklistTemplateScreen({
    super.key,
    this.initialTemplate,
  });

  @override
  State<CreateChecklistTemplateScreen> createState() =>
      _CreateChecklistTemplateScreenState();
}

class _CreateChecklistTemplateScreenState
    extends State<CreateChecklistTemplateScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();

  // Datos fijos según tu requerimiento
  static const String _empresaMandante = 'MINERA LOS PELAMBRES/AMSA';
  static const String _contrato =
      'PV3 Montaje Electromecánico - Ampliación Desaladora - 4540007864';

  bool _isSaving = false;
  /// Preguntas textuales independientes
final List<TextEditingController> _textQuestions = [];


  /// Secciones de inspección (apartados)
  final List<_InspectionSection> _sections = [];

  /// Si es edición, guardamos el ID del documento existente
  String? _existingTemplateId;

  /// Tipo de equipo / vehículo asociado a esta plantilla
  String? _selectedTipo;

  /// Lista de tipos válidos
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

  @override
  void initState() {
    super.initState();
    _setupFromInitialTemplate();
  }

  void _setupFromInitialTemplate() {
  final tmpl = widget.initialTemplate;

  if (tmpl == null) {
    _sections.add(_InspectionSection());
    return;
  }

  _existingTemplateId = tmpl.id;
  _nameController.text = tmpl.name;
  _selectedTipo = tmpl.tipo.isNotEmpty ? tmpl.tipo : null;

  _sections.clear();

  // 🔥 Cargar secciones desde el modelo — SIN rawData
  for (final sec in tmpl.sections) {
    final section = _InspectionSection();
    section.titleController.text = sec.title;

    section.items.clear();

    if (sec.questions.isEmpty) {
      // Si no hay preguntas, agregamos una vacía
      section.items.add(_InspectionItem());
    } else {
      // Convertimos preguntas en items editables
      for (final q in sec.questions) {
        final item = _InspectionItem();
        item.labelController.text = q.label;
        item.isCritical = q.critical;
        section.items.add(item);
      }
    }

    _sections.add(section);
  }

  if (_sections.isEmpty) {
    _sections.add(_InspectionSection());
  }

  // 🔥 Cargar preguntas textuales
  _textQuestions.clear();
  if (tmpl.textQuestions.isNotEmpty) {
    for (final txt in tmpl.textQuestions) {
      _textQuestions.add(TextEditingController(text: txt));
    }
  }
}


  @override
  void dispose() {
    _nameController.dispose();
    for (final s in _sections) {
      s.titleController.dispose();
      for (final item in s.items) {
        item.labelController.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _saveTemplate() async {
  if (!_formKey.currentState!.validate()) return;

  // Filtrar secciones e ítems vacíos
  final filteredSections = _sections
      .map((s) {
        final validItems = s.items
            .where((item) => item.labelController.text.trim().isNotEmpty)
            .toList();

        return _InspectionSection.copyFrom(
          s,
          items: validItems,
        );
      })
      .where((s) =>
          s.titleController.text.trim().isNotEmpty && s.items.isNotEmpty)
      .toList();

  if (filteredSections.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Debes definir al menos un apartado con al menos un ítem de inspección.'),
      ),
    );
    return;
  }

  if (_selectedTipo == null || _selectedTipo!.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Debes seleccionar el tipo de equipo/vehículo.'),
      ),
    );
    return;
  }

  setState(() {
    _isSaving = true;
  });

  try {
    final user = FirebaseAuth.instance.currentUser;

    // ==============================================================
    // 🔥 GENERAR SECCIONES Y PREGUNTAS EXACTO COMO EL SISTEMA ANTIGUO
    // ==============================================================
    final sectionsToSave = filteredSections.asMap().entries.map((secEntry) {
      final secIndex = secEntry.key;
      final sec = secEntry.value;

      // Convertir los items en PREGUNTAS con IDs q_0_0
      sec.items.asMap().entries.map((qEntry) {
        final qIndex = qEntry.key;
        final item = qEntry.value;

        return {
          'id': 'q_${secIndex}_${qIndex}',  // 👈🔥 ID EXACTO QUE USABA EL SISTEMA ANTIGUO
          'label': item.labelController.text.trim(),
          'type': 'goodBad',
          'critical': item.isCritical,
          'required': false,
          'answer': null,
        };
      }).toList();

      return {
        'id': 'section_$secIndex',
        'title': sec.titleController.text.trim(),
        'items': sec.items.map((item) {
  return {
    'label': item.labelController.text.trim(),
    'critical': item.isCritical,
  };
}).toList(),

      };
    }).toList();

    // ==============================================================
    // 🔥 PREGUNTAS TEXTUALES (las que el operador debe escribir)
    // ==============================================================
    final textQuestions = _textQuestions
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    // ==============================================================
    // 🔥 PAYLOAD COMPLETO
    // ==============================================================
    final payload = {
      'name': _nameController.text.trim(),
      'empresaMandante': _empresaMandante,
      'contrato': _contrato,
      'tipo': _selectedTipo,
      'createdBy': user?.uid,
      'createdAt': FieldValue.serverTimestamp(),

      'sections': sectionsToSave,
      'textQuestions': textQuestions,   // 👈🔥 AGREGADO
    };

    final col = FirebaseFirestore.instance.collection('checklist_templates');

    if (_existingTemplateId == null) {
      await col.add(payload);
    } else {
      await col.doc(_existingTemplateId!).update(payload);
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _existingTemplateId == null
              ? 'Plantilla creada correctamente'
              : 'Plantilla actualizada correctamente',
        ),
      ),
    );

    Navigator.of(context).pop();
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error al guardar plantilla: $e'),
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        _isSaving = false;
      });
    }
  }
}


  void _addSection() {
    setState(() {
      _sections.add(_InspectionSection());
    });
  }

  void _removeSection(int index) {
    if (_sections.length == 1) return;
    setState(() {
      final section = _sections[index];
      section.titleController.dispose();
      for (final item in section.items) {
        item.labelController.dispose();
      }
      _sections.removeAt(index);
    });
  }

  void _addItem(int sectionIndex) {
    setState(() {
      _sections[sectionIndex].items.add(_InspectionItem());
    });
  }

  void _removeItem(int sectionIndex, int itemIndex) {
    final section = _sections[sectionIndex];
    if (section.items.length == 1) return;
    setState(() {
      section.items[itemIndex].labelController.dispose();
      section.items.removeAt(itemIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _existingTemplateId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'Editar plantilla de checklist'
              : 'Nueva plantilla de checklist',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // NOMBRE DEL CHECKLIST
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del checklist',
                  hintText: 'Ej: Checklist diario camioneta liviana',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa un nombre para el checklist';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // TIPO DE EQUIPO / VEHÍCULO
              DropdownButtonFormField<String>(
                value: _selectedTipo,
                decoration: const InputDecoration(
                  labelText: 'Tipo de equipo / vehículo',
                  border: OutlineInputBorder(),
                ),
                items: _vehicleTypes.map((t) {
                  return DropdownMenuItem(
                    value: t,
                    child: Text(t),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedTipo = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecciona el tipo de equipo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // EMPRESA MANDANTE Y CONTRATO (fijos)
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Empresa mandante',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _empresaMandante,
                        style: TextStyle(fontSize: 14),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Nombre y N° de contrato',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _contrato,
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // a) Identificación del equipo
              const Text(
                'a) Identificación del equipo',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              const Text(
                'Este bloque se llenará automáticamente al ejecutar el checklist, '
                'tomando los datos del equipo seleccionado desde Firebase (colección "equipos").',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 12),

              // b) Identificación del conductor
              const Text(
                'b) Identificación del conductor',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              const Text(
                'Este bloque se llenará con los datos del operador (conductor) seleccionado, '
                'tomados desde la colección "operador" en Firebase.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 16),

              // c) Inspección (apartados + ítems)
              const Text(
                'c) Inspección',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              const Text(
                'Crea apartados (secciones) y dentro de cada uno agrega los ítems que quieras. '
                'Cada ítem tendrá respuesta Bueno / Malo y puedes marcarlo como crítico.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 8),

              ..._sections.asMap().entries.map((entry) {
                final sectionIndex = entry.key;
                final section = entry.value;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Apartado ${sectionIndex + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (_sections.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _removeSection(sectionIndex),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: section.titleController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del apartado',
                            hintText: 'Ej: Cabina, Documentación, Neumáticos...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Ítems de este apartado
                        ...section.items.asMap().entries.map((itemEntry) {
                          final itemIndex = itemEntry.key;
                          final item = itemEntry.value;

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.grey.shade300,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Ítem ${itemIndex + 1}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    if (section.items.length > 1)
                                      IconButton(
                                        icon: const Icon(
                                            Icons.delete_forever_outlined),
                                        onPressed: () => _removeItem(
                                            sectionIndex, itemIndex),
                                      ),
                                  ],
                                ),
                                TextFormField(
                                  controller: item.labelController,
                                  decoration: const InputDecoration(
                                    labelText: 'Descripción del ítem',
                                    hintText:
                                        'Ej: Parabrisas sin fisuras, luces operativas...',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Text(
                                      'Crítico:',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                    const SizedBox(width: 4),
                                    Switch(
                                      value: item.isCritical,
                                      onChanged: (val) {
                                        setState(() {
                                          item.isCritical = val;
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'Si está marcado como crítico, una respuesta "Malo" '
                                        'puede generar alerta o bloqueo del equipo.',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),

                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => _addItem(sectionIndex),
                            icon: const Icon(Icons.add),
                            label: const Text('Agregar ítem'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),

              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addSection,
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('Agregar apartado'),
                ),
              ),

              const SizedBox(height: 16),
              // -------------------------------
// d) Preguntas textuales adicionales
// -------------------------------
const Text(
  'd) Preguntas textuales',
  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
),
const SizedBox(height: 8),

..._textQuestions.asMap().entries.map((entry) {
  final index = entry.key;
  final controller = entry.value;

  return Card(
    margin: const EdgeInsets.symmetric(vertical: 6),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: "Pregunta textual",
              border: OutlineInputBorder(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              icon: const Icon(Icons.delete_forever_outlined),
              onPressed: () {
                setState(() {
                  _textQuestions.removeAt(index);
                });
              },
            ),
          )
        ],
      ),
    ),
  );
}).toList(),

TextButton.icon(
  onPressed: () {
    setState(() {
      _textQuestions.add(TextEditingController());
    });
  },
  icon: const Icon(Icons.add),
  label: const Text("Agregar pregunta textual"),
),

const SizedBox(height: 20),

SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveTemplate,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                      
                  label: Text(
                    _isSaving
                        ? 'Guardando...'
                        : (isEditing ? 'Guardar cambios' : 'Guardar plantilla'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modelo interno de apartado de inspección
class _InspectionSection {
  final TextEditingController titleController;
  final List<_InspectionItem> items;

  _InspectionSection({
    TextEditingController? titleController,
    List<_InspectionItem>? items,
  })  : titleController = titleController ?? TextEditingController(),
        items = items ?? [ _InspectionItem() ];

  // Constructor de copia para filtrado
  _InspectionSection.copyFrom(
    _InspectionSection other, {
    List<_InspectionItem>? items,
  })  : titleController = other.titleController,
        items = items ?? other.items;
}

/// Ítem de inspección dentro de un apartado
class _InspectionItem {
  final TextEditingController labelController;
  bool isCritical;

  _InspectionItem({
    TextEditingController? labelController,
    // ignore: unused_element_parameter
    this.isCritical = false,
  }) : labelController = labelController ?? TextEditingController();
}
