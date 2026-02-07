import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:inventario_app/models/checklist_models.dart';

/// ---------------------------------------------------------------------------
/// PARSEAR TIPO DE PREGUNTA (ROBUSTO)
/// ---------------------------------------------------------------------------
QuestionType _parseQuestionType(dynamic raw) {
  switch (raw) {
    case 'text':
      return QuestionType.text;
    case 'number':
      return QuestionType.number;
    case 'goodBad':
    case 'bueno_malo':
    case 'boolean':
    case null:
    default:
      return QuestionType.goodBad;
  }
}

/// ---------------------------------------------------------------------------
/// PARSEAR ITEMS (LIST O MAP)  🔥 CLAVE
/// ---------------------------------------------------------------------------
List<FormQuestion> _parseItems(
  dynamic rawItems,
  int sectionIndex,
) {
  if (rawItems == null) return [];

  final List<FormQuestion> questions = [];

  // =========================
  // CASO 1: LIST
  // =========================
  if (rawItems is List) {
    for (int j = 0; j < rawItems.length; j++) {
      final item = rawItems[j] as Map<String, dynamic>? ?? {};
      final label = (item['label'] as String?)?.trim();
      if (label == null || label.isEmpty) continue;

      questions.add(
        FormQuestion(
          id: 'q_${sectionIndex}_$j',
          label: label,
          type: _parseQuestionType(item['type']),
          critical: item['critical'] == true,
          required: item['required'] == true,
        ),
      );
    }
  }

  // =========================
  // CASO 2: MAP  (🔥 TU CASO REAL)
  // =========================
  else if (rawItems is Map) {
    final ordered = rawItems.entries.toList()
      ..sort(
        (a, b) => a.key.toString().compareTo(b.key.toString()),
      );

    for (final entry in ordered) {
      final item = entry.value as Map<String, dynamic>? ?? {};
      final label = (item['label'] as String?)?.trim();
      if (label == null || label.isEmpty) continue;

      questions.add(
        FormQuestion(
          id: 'q_${sectionIndex}_${entry.key}',
          label: label,
          type: _parseQuestionType(item['type']),
          critical: item['critical'] == true,
          required: item['required'] == true,
        ),
      );
    }
  }

  return questions;
}

/// ---------------------------------------------------------------------------
/// CARGAR UNA PLANTILLA ESPECÍFICA
/// ---------------------------------------------------------------------------
Future<ChecklistTemplate?> loadChecklistTemplateFromFirestore(
  String templateId,
) async {
  if (templateId.isEmpty) return null;

  final doc = await FirebaseFirestore.instance
      .collection('checklist_templates')
      .doc(templateId)
      .get();

  if (!doc.exists) return null;

  final data = doc.data() as Map<String, dynamic>;

  final sectionsRaw = data['sections'] as List? ?? [];
  final List<FormSection> sections = [];

  for (int i = 0; i < sectionsRaw.length; i++) {
    final sec = sectionsRaw[i] as Map<String, dynamic>? ?? {};
    final title = (sec['title'] as String?)?.trim();
    if (title == null || title.isEmpty) continue;

    final rawItems = sec['questions'] ?? sec['items'];
    final questions = _parseItems(rawItems, i);

    if (questions.isNotEmpty) {
      sections.add(
        FormSection(
          id: 'section_$i',
          title: title,
          questions: questions,
        ),
      );
    }
  }

  return ChecklistTemplate(
    id: doc.id,
    name: data['name'] as String? ?? 'Checklist sin nombre',
    empresaMandante: data['empresaMandante'],
    contrato: data['contrato'],
    tipo: data['tipo'] as String? ?? '',
    sections: sections,
    textQuestions: (data['textQuestions'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [],
  );
}

/// ---------------------------------------------------------------------------
/// CARGAR TODAS LAS PLANTILLAS
/// ---------------------------------------------------------------------------
Future<List<ChecklistTemplate>> loadAllChecklistTemplatesFromFirestore() async {
  final snap = await FirebaseFirestore.instance
      .collection('checklist_templates')
      .get();

  final List<ChecklistTemplate> list = [];

  for (final doc in snap.docs) {
    final data = doc.data();

    final sectionsRaw = data['sections'] as List? ?? [];
    final List<FormSection> sections = [];

    for (int i = 0; i < sectionsRaw.length; i++) {
      final sec = sectionsRaw[i] as Map<String, dynamic>? ?? {};
      final title = (sec['title'] as String?)?.trim();
      if (title == null || title.isEmpty) continue;

      final rawItems = sec['questions'] ?? sec['items'];
      final questions = _parseItems(rawItems, i);

      if (questions.isNotEmpty) {
        sections.add(
          FormSection(
            id: 'section_$i',
            title: title,
            questions: questions,
          ),
        );
      }
    }

    final template = ChecklistTemplate(
      id: doc.id,
      name: data['name'] ?? '',
      empresaMandante: data['empresaMandante'],
      contrato: data['contrato'],
      tipo: data['tipo'] ?? '',
      sections: sections,
      textQuestions: (data['textQuestions'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );

    // 🔥 IMPORTANTE: normalizar IDs
    template.normalizeQuestionIds();

    list.add(template);
  }

  return list;
}
