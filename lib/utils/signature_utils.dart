import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class SignatureUtils {
  static const double _width = 600;
  static const double _height = 260;

  // ============================================================
  // Exporta firma final (firma + línea + nombre + rut)
  // ============================================================
  static Future<Uint8List?> exportFinalSignature({
    required Uint8List signatureBytes,
    required String nombre,
    required String rut,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    // Fondo transparente
    canvas.drawColor(Colors.transparent, ui.BlendMode.src);

    final signatureImage = await _decodeImage(signatureBytes);

    final sigW = signatureImage.width.toDouble();
    final sigH = signatureImage.height.toDouble();

    const maxSigHeight = 120;
    const horizontalMargin = 80;

    final maxSigWidth = _width - horizontalMargin;
    final scale = [
      maxSigWidth / sigW,
      maxSigHeight / sigH,
    ].reduce((a, b) => a < b ? a : b);

    final dstW = sigW * scale;
    final dstH = sigH * scale;

    final offsetX = (_width - dstW) / 2;
    const offsetY = 20.0;

    canvas.drawImageRect(
      signatureImage,
      Rect.fromLTWH(0, 0, sigW, sigH),
      Rect.fromLTWH(offsetX, offsetY, dstW, dstH),
      Paint(),
    );

    // Línea
    const lineY = 170.0;
    canvas.drawLine(
      const Offset(60, lineY),
      const Offset(_width - 60, lineY),
      Paint()
        ..color = Colors.black
        ..strokeWidth = 2,
    );

    // Texto
    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    // Nombre
    textPainter.text = TextSpan(
      text: nombre,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),
    );
    textPainter.layout(maxWidth: _width);
    textPainter.paint(
      canvas,
      Offset((_width - textPainter.width) / 2, lineY + 8),
    );

    // RUT
    if (rut.trim().isNotEmpty) {
      textPainter.text = TextSpan(
        text: rut,
        style: const TextStyle(
          fontSize: 18,
          color: Colors.black54,
        ),
      );
      textPainter.layout(maxWidth: _width);
      textPainter.paint(
        canvas,
        Offset((_width - textPainter.width) / 2, lineY + 34),
      );
    }

    final picture = recorder.endRecording();
    final img =
        await picture.toImage(_width.toInt(), _height.toInt());

    final bytes =
        await img.toByteData(format: ui.ImageByteFormat.png);

    return bytes?.buffer.asUint8List();
  }

  // ============================================================
  // Decode helper
  // ============================================================
  static Future<ui.Image> _decodeImage(Uint8List bytes) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, c.complete);
    return c.future;
  }
}
