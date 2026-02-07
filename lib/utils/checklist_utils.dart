import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:inventario_app/models/checklist_models.dart';


// ======================================================
// MODELO: Punto de daño
// ======================================================
class DamagePoint {
  final double x;
  final double y;

  DamagePoint(this.x, this.y);

  Map<String, dynamic> toMap() => {'x': x, 'y': y};

  factory DamagePoint.fromMap(Map<String, dynamic> map) {
    return DamagePoint(
      (map['x'] as num).toDouble(),
      (map['y'] as num).toDouble(),
    );
  }
}


// ======================================================
// LÓGICA: Validación checklist
// ======================================================
class ChecklistValidationResult {
  final int missingCount;
  final List<String> missingItems;

  ChecklistValidationResult(this.missingCount, this.missingItems);
}

ChecklistValidationResult validateChecklist(ChecklistTemplate template) {
  int missingCount = 0;
  final missingItems = <String>[];

  for (final section in template.sections) {
    for (final q in section.questions) {
      if (q.type == QuestionType.goodBad) {
        final ans = (q.answer as String?)?.toLowerCase().trim();
        if (ans != 'bueno' && ans != 'malo') {
          missingCount++;
          missingItems.add('• ${q.label} (${section.title})');
        }
      }
    }
  }

  return ChecklistValidationResult(missingCount, missingItems);
}


// ======================================================
// LÓGICA: Evaluación final del checklist
// ======================================================
String evaluateChecklistState({
  required ChecklistTemplate template,
  required Map<String, String> observations,
}) {
  bool hasCriticalBad = false;
  bool hasMinorIssues = false;

  for (final section in template.sections) {
    for (final q in section.questions) {
      if (q.critical == true && q.answer == 'malo') {
        hasCriticalBad = true;
      }

      if (q.critical == false && q.answer == 'malo') {
        hasMinorIssues = true;
      }

      if (observations[q.id]?.trim().isNotEmpty == true) {
        hasMinorIssues = true;
      }
    }
  }

  if (hasCriticalBad) return 'NO APTO';
  if (hasMinorIssues) return 'APTO CON OBSERVACIONES';
  return 'APTO';
}


// ======================================================
// LÓGICA: Serializar daños
// ======================================================
Map<String, dynamic> serializeDamagePoints(
    Map<String, List<DamagePoint>> damagePoints,
    bool hasDents,
) {
  if (!hasDents) return {};

  return {
    'front': damagePoints['front']!.map((p) => p.toMap()).toList(),
    'back': damagePoints['back']!.map((p) => p.toMap()).toList(),
    'left': damagePoints['left']!.map((p) => p.toMap()).toList(),
    'right': damagePoints['right']!.map((p) => p.toMap()).toList(),
  };
}


// ======================================================
// WIDGET: Vista de daños reales del vehículo
// ======================================================
class RealVehicleDamageView extends StatefulWidget {
  final String imageAsset;
  final List<DamagePoint> points;
  final ValueChanged<List<DamagePoint>> onChanged;

  const RealVehicleDamageView({
    super.key,
    required this.imageAsset,
    required this.points,
    required this.onChanged,
  });

  @override
  State<RealVehicleDamageView> createState() => _RealVehicleDamageViewState();
}

class _RealVehicleDamageViewState extends State<RealVehicleDamageView> {
  ui.Image? _decodedImage;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await rootBundle.load(widget.imageAsset);
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes.buffer.asUint8List(), completer.complete);
    _decodedImage = await completer.future;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_decodedImage == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final aspect = _decodedImage!.width / _decodedImage!.height;

    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxW = constraints.maxWidth;
          final boxH = constraints.maxHeight;

          return GestureDetector(
            onTapDown: (details) {
              final imgW = _decodedImage!.width.toDouble();
              final imgH = _decodedImage!.height.toDouble();

              final scale = math.min(boxW / imgW, boxH / imgH);
              final renderW = imgW * scale;
              final renderH = imgH * scale;

              final offsetX = (boxW - renderW) / 2;
              final offsetY = (boxH - renderH) / 2;

              final tap = details.localPosition;
              final nx = ((tap.dx - offsetX) / renderW).clamp(0.0, 1.0);
              final ny = ((tap.dy - offsetY) / renderH).clamp(0.0, 1.0);

              widget.onChanged(
                List<DamagePoint>.from(widget.points)
                  ..add(DamagePoint(nx, ny)),
              );
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(widget.imageAsset, fit: BoxFit.contain),
                ),
                ...widget.points.map((p) {
                  final imgW = _decodedImage!.width.toDouble();
                  final imgH = _decodedImage!.height.toDouble();
                  final scale = math.min(boxW / imgW, boxH / imgH);
                  final renderW = imgW * scale;
                  final renderH = imgH * scale;

                  final offsetX = (boxW - renderW) / 2;
                  final offsetY = (boxH - renderH) / 2;

                  return Positioned(
                    left: offsetX + p.x * renderW - 10,
                    top: offsetY + p.y * renderH - 10,
                    child: const Icon(Icons.location_on,
                        color: Colors.red, size: 22),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
