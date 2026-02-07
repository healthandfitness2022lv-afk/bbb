// ============================================================================
// TIPOS DE PREGUNTA
// ============================================================================

enum QuestionType {
  goodBad,   // Bueno / Malo
  text,      // Texto libre
  number,    // Número
}

// ============================================================================
// PREGUNTA INDIVIDUAL
// ============================================================================

class FormQuestion {
  String id;                     // 🔥 mutable para normalización
  final String label;
  final QuestionType type;
  final bool critical;
  final bool required;
  dynamic answer;

  FormQuestion({
    required this.id,
    required this.label,
    required this.type,
    this.critical = false,
    this.required = false,
    this.answer,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'type': type.name,
      'critical': critical,
      'required': required,
      'answer': answer,
    };
  }

  factory FormQuestion.fromMap(Map<String, dynamic> map) {
    return FormQuestion(
      id: (map['id'] ?? '').toString(),
      label: map['label'] ?? '',
      type: map['type'] != null && map['type'] is String
    ? QuestionType.values.firstWhere(
        (e) => e.name.toLowerCase() == map['type'].toString().toLowerCase(),
        orElse: () => QuestionType.goodBad,
      )
    : QuestionType.goodBad,
      critical: map['critical'] ?? false,
      required: map['required'] ?? false,
      answer: map['answer'],
    );
  }
}

// ============================================================================
// SECCIÓN DEL CHECKLIST
// ============================================================================

class FormSection {
  final String id;
  final String title;
  final List<FormQuestion> questions;

  FormSection({
    required this.id,
    required this.title,
    required this.questions,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'questions': questions.map((q) => q.toMap()).toList(),
    };
  }

  /// COMPATIBILIDAD hacia atrás:
  /// - Si viene "questions", úsalo
  /// - Si viene "items", conviértelo a preguntas goodBad
  factory FormSection.fromMap(Map<String, dynamic> map) {
    final List<FormQuestion> loadedQuestions = [];

    // Formato nuevo
    if (map['questions'] != null) {
      for (final q in (map['questions'] as List)) {
        loadedQuestions.add(FormQuestion.fromMap(q));
      }
    }

    return FormSection(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      questions: loadedQuestions,
    );
  }
}


// ============================================================================
// 🔥 PARSER UNIVERSAL PARA ITEMS (acepta lista o mapa)
// ============================================================================
List<FormQuestion> _parseItems(dynamic rawItems) {
  List<FormQuestion> questions = [];

  // CASO 1 → items es LISTA
  if (rawItems is List) {
    for (int i = 0; i < rawItems.length; i++) {
      final item = rawItems[i];
      if (item is Map<String, dynamic>) {
        questions.add(FormQuestion(
          id: i.toString(),
          label: item["label"] ?? "",
          type: QuestionType.goodBad,
          critical: item["critical"] == true,
        ));
      }
    }
  }

  // CASO 2 → items es MAPA
  else if (rawItems is Map<String, dynamic>) {
    final orderedItems = rawItems.entries.toList()
      ..sort((a, b) => int.parse(a.key).compareTo(int.parse(b.key)));

    for (final entry in orderedItems) {
      final item = entry.value;
      if (item is Map<String, dynamic>) {
        questions.add(FormQuestion(
          id: entry.key,
          label: item["label"] ?? "",
          type: QuestionType.goodBad,
          critical: item["critical"] == true,
        ));
      }
    }
  }

  return questions;
}


// ============================================================================
// CHECKLIST TEMPLATE COMPLETO
// ============================================================================

class ChecklistTemplate {
  final String id;
  final String name;

  final String? empresaMandante;
  final String? contrato;
  final String tipo;

  final List<FormSection> sections;

  final List<String> textQuestions;

  ChecklistTemplate({
    required this.id,
    required this.name,
    this.empresaMandante,
    this.contrato,
    required this.tipo,
    required this.sections,
    this.textQuestions = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'empresaMandante': empresaMandante,
      'contrato': contrato,
      'tipo': tipo,
      'sections': sections.map((s) => s.toMap()).toList(),
      'textQuestions': textQuestions,
    };
  }

  factory ChecklistTemplate.fromMap(String id, Map<String, dynamic> map) {
  final rawSections = map['sections'];

  List<FormSection> parsedSections = [];

  // =============================================================
  // 🔥 CASO 1: sections ES LISTA
  // =============================================================
  if (rawSections is List) {
    for (int si = 0; si < rawSections.length; si++) {
      final sec = rawSections[si] as Map<String, dynamic>;

      final items = _parseItems(sec['items']);

      parsedSections.add(FormSection(
        id: sec['id'] ?? "section_$si",
        title: sec['title'] ?? "",
        questions: items,
      ));
    }
  }

  // =============================================================
  // 🔥 CASO 2: sections ES MAPA
  // =============================================================
  else if (rawSections is Map<String, dynamic>) {
    final ordered = rawSections.entries.toList()
      ..sort((a, b) {
        final ai = int.tryParse(a.key.split("_").last) ?? 0;
        final bi = int.tryParse(b.key.split("_").last) ?? 0;
        return ai.compareTo(bi);
      });

    for (final entry in ordered) {
      final sec = entry.value;

      final items = _parseItems(sec['items']);

      parsedSections.add(FormSection(
        id: sec['id'] ?? entry.key,
        title: sec['title'] ?? "",
        questions: items,
      ));
    }
  }

  return ChecklistTemplate(
    id: id,
    name: map['name'] ?? '',
    empresaMandante: map['empresaMandante'],
    contrato: map['contrato'],
    tipo: map['tipo'] ?? '',
    sections: parsedSections,
    textQuestions: map['textQuestions'] != null
        ? List<String>.from(map['textQuestions'])
        : [],
  );
}


}

// ============================================================================
// 🔥 EXTENSIÓN PARA NORMALIZAR TODAS LAS IDs DE PREGUNTAS
// ============================================================================

extension ChecklistTemplateFix on ChecklistTemplate {
  void normalizeQuestionIds() {
    for (int si = 0; si < sections.length; si++) {
      final section = sections[si];

      for (int qi = 0; qi < section.questions.length; qi++) {
        final question = section.questions[qi];

        // Regenera ID consistente
        question.id = "q_${si}_${qi}";

        // Limpia respuestas heredadas para evitar errores
        question.answer = null;
      }
    }
    
  }

  
}
