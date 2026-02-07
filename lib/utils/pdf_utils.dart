import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:inventario_app/presentation/plotter/plotter_job.dart';
import 'package:inventario_app/presentation/plotter/senaleticas_manager.dart';
import 'package:inventario_app/presentation/plotter/senaletica.dart';

class PdfUtils {
  // ---------------------------------------------------
  // DESCARGA IMAGEN DESDE URL
  // ---------------------------------------------------
  static Future<Uint8List> networkImage(String url) async {
    final response = await http.get(Uri.parse(url));
    return response.bodyBytes;
  }

  // ---------------------------------------------------
  // PDF PRINCIPAL
  // ---------------------------------------------------
  static Future<Uint8List> generateReporteDepartamentosPdf({
    required List<PlotterJob> jobs,
    required DateTime desde,
    required DateTime hasta,
    required List<String> departamentosSeleccionados,
  }) async {
    final pdf = pw.Document();
    final senaleticaManager = SenaleticasManager();

    // LOGO
    final logoBytes =
        (await rootBundle.load('assets/images/bonatti_logo.jpeg'))
            .buffer
            .asUint8List();

    // ---------------------------------------------------
    // CARGAR SEÑALÉTICAS (UNA VEZ)
    // ---------------------------------------------------
    final Map<String, Senaletica> senaleticasMap = {};

    for (final job in jobs) {
      for (final item in job.items) {
        if (!senaleticasMap.containsKey(item.senaleticaId)) {
          final s =
              await senaleticaManager.getSenaleticaById(item.senaleticaId);
          senaleticasMap[item.senaleticaId] = s;
        }
      }
    }

    // ---------------------------------------------------
    // CACHE IMÁGENES
    // ---------------------------------------------------
    final Map<String, Uint8List> imagenesCache = {};

    for (final s in senaleticasMap.values) {
      if (s.imagenUrl != null) {
        try {
          imagenesCache[s.imagenUrl!] =
              await networkImage(s.imagenUrl!);
        } catch (_) {
          imagenesCache[s.imagenUrl!] = Uint8List(0);
        }
      }
    }

    // ---------------------------------------------------
    // AGRUPAR POR DEPARTAMENTO
    // ---------------------------------------------------
    final Map<String, List<PlotterJob>> porDepto = {};

    for (final job in jobs) {
      if (!departamentosSeleccionados.contains(job.departamento)) continue;
      porDepto.putIfAbsent(job.departamento, () => []);
      porDepto[job.departamento]!.add(job);
    }

    // ---------------------------------------------------
    // MULTIPÁGINA
    // ---------------------------------------------------
    pdf.addPage(
      pw.MultiPage(
        margin: const pw.EdgeInsets.all(24),
        header: (ctx) => _headerBonatti(ctx, logoBytes, desde, hasta),
        build: (ctx) {
          final widgets = <pw.Widget>[];

          // ---------------------------------------------------
          // SECCIÓN POR DEPARTAMENTO
          // ---------------------------------------------------
          porDepto.forEach((depto, lista) {
            if (widgets.isNotEmpty) widgets.add(pw.NewPage());

            widgets.add(
              pw.Text(
                depto.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            );

            widgets.add(pw.SizedBox(height: 8));

            for (final job in lista) {
              final fecha =
                  "${job.fecha.day}/${job.fecha.month}/${job.fecha.year}";

              widgets.add(
                pw.Text(
                  "$fecha - Solicitado por: ${job.solicitante}",
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              );

              widgets.add(pw.SizedBox(height: 6));

              for (final item in job.items) {
                final sen = senaleticasMap[item.senaleticaId]!;
                final url = sen.imagenUrl;

                final areaM2 =
                    (item.anchoCm / 100) *
                    (item.altoCm / 100) *
                    item.cantidad;

                pw.Widget imgWidget;

                if (url != null &&
                    imagenesCache.containsKey(url) &&
                    imagenesCache[url]!.isNotEmpty) {
                  imgWidget = pw.Image(
                    pw.MemoryImage(imagenesCache[url]!),
                    width: 35,
                    height: 35,
                    fit: pw.BoxFit.cover,
                  );
                } else {
                  imgWidget = pw.Container(
                    width: 35,
                    height: 35,
                    color: PdfColor.fromInt(0xFFDDDDDD),
                  );
                }

                widgets.add(
                  pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        imgWidget,
                        pw.SizedBox(width: 10),
                        pw.Expanded(
                          child: pw.Text(
                            "${item.nombre} (x${item.cantidad})\n"
                            "Medida: ${item.anchoCm}×${item.altoCm} cm · "
                            "Tipo: ${item.tipo} · "
                            "Área: ${areaM2.toStringAsFixed(2)} m²",
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              widgets.add(pw.SizedBox(height: 10));
            }
          });

          // ---------------------------------------------------
          // CONSOLIDADO FINAL POR DEPARTAMENTO
          // ---------------------------------------------------
          widgets.add(pw.NewPage());

          widgets.add(
            pw.Text(
              "CONSOLIDADO FINAL POR DEPARTAMENTO",
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          );

          widgets.add(pw.SizedBox(height: 16));

          porDepto.forEach((depto, lista) {
            widgets.add(
              pw.Text(
                depto.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            );

            double totalM2 = 0;

            for (final job in lista) {
              for (final item in job.items) {
                totalM2 +=
                    (item.anchoCm / 100) *
                    (item.altoCm / 100) *
                    item.cantidad;
              }
            }

            widgets.add(
              pw.Text(
                "Superficie total: ${totalM2.toStringAsFixed(2)} m²",
                style: const pw.TextStyle(fontSize: 11),
              ),
            );

            widgets.add(pw.SizedBox(height: 12));
          });

          return widgets;
        },
      ),
    );

    return pdf.save();
  }

  // ---------------------------------------------------
  // HEADER
  // ---------------------------------------------------
  static pw.Widget _headerBonatti(
    pw.Context ctx,
    Uint8List logo,
    DateTime desde,
    DateTime hasta,
  ) {
    final rango =
        "${desde.day}/${desde.month}/${desde.year} - ${hasta.day}/${hasta.month}/${hasta.year}";

    if (ctx.pageNumber == 1) {
      return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                "REPORTE DE SOLICITUDES POR DEPARTAMENTO",
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                "Rango: $rango",
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
          pw.Image(pw.MemoryImage(logo), width: 70),
        ],
      );
    }

    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Image(pw.MemoryImage(logo), width: 70),
    );
  }
}
