import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:image/image.dart' as img;
import 'package:inventario_app/models/checklist_models.dart';
import 'dart:math' as math;


// ======================================================
// HELPER DE CELDAS DE TABLAS
// ======================================================
pw.Widget _cellLabelValue(String label, String value) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(4),
    child: pw.RichText(
      text: pw.TextSpan(
        style: const pw.TextStyle(fontSize: 9),
        children: [
          pw.TextSpan(text: "$label "),
          pw.TextSpan(
            text: value,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    ),
  );
}

// ======================================================
// BLOQUE COMPLETO DE UNA SECCIÓN (NUNCA SE CORTA)
// ======================================================
pw.Widget buildSectionBlock(
  FormSection section,
  Map<String, dynamic> answers,
  Map<String, dynamic> observations,
) {
  final children = <pw.Widget>[];

  // Título de sección
  children.add(
    pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(6),
      color: PdfColors.blue50,
      child: pw.Text(
        section.title,
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
    ),
  );

  for (final q in section.questions) {
  final rawAns = answers[q.id];

  // -------------------------------
  // Tipo: Texto libre
  // -------------------------------
  if (q.type == QuestionType.text) {
    children.add(
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(width: 0.3, color: PdfColors.black),
        ),
        padding: const pw.EdgeInsets.all(6),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              q.label,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              rawAns?.toString().trim().isNotEmpty == true
                  ? rawAns.toString()
                  : "—",
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );

    continue;
  }

  // -------------------------------
  // Tipo: Número
  // -------------------------------
  if (q.type == QuestionType.number) {
    children.add(
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(width: 0.3, color: PdfColors.black),
        ),
        padding: const pw.EdgeInsets.all(6),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              q.label,
              style: pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              rawAns?.toString().isNotEmpty == true ? rawAns.toString() : "—",
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );

    continue;
  }

  // -------------------------------
  // Tipo: Bueno/Malo (tu código actual)
  // -------------------------------
  // Normalizar respuesta
final ans = (rawAns ?? "")
    .toString()
    .trim()
    .toLowerCase(); // 🔥 hace "Bueno" → "bueno", " MALO " → "malo"


    children.add(
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(width: 0.3, color: PdfColors.black),
        ),
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        child: pw.Row(
  crossAxisAlignment: pw.CrossAxisAlignment.center,
  children: [

    // Título + marca de crítico
    pw.Expanded(
      child: pw.Row(
        children: [
          pw.Text(
            q.label,
            style: const pw.TextStyle(fontSize: 9),
          ),

          if (q.critical)
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 4),
              child: pw.Text(
                "(crítico)",
                style: pw.TextStyle(
                  fontSize: 7,
                  color: PdfColors.red,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    ),

pw.Container(
  width: 20,
  height: 20,
  decoration: pw.BoxDecoration(
    border: pw.Border.all(
      color: ans == "bueno"
          ? PdfColors.green800
          : ans == "malo"
              ? PdfColors.red800
              : PdfColors.grey600,
      width: 2,
    ),
    borderRadius: pw.BorderRadius.circular(3),
  ),
  child: pw.Stack(
    children: [
      if (ans == "bueno") ...[
        // Check corto
        pw.Positioned(
          left: 3,
          top: 10,
          child: pw.Transform.rotate(
            angle: -0.8,
            child: pw.Container(width: 6, height: 2.5, color: PdfColors.green800),
          ),
        ),
        // Check largo
        pw.Positioned(
          left: 8,
          top: 8,
          child: pw.Transform.rotate(
            angle: 0.5,
            child: pw.Container(width: 10, height: 2.5, color: PdfColors.green800),
          ),
        ),
      ],

      if (ans == "malo") ...[
        pw.Positioned(
          left: 4,
          top: 4,
          child: pw.Transform.rotate(
            angle: 0.8,
            child: pw.Container(width: 12, height: 2.5, color: PdfColors.red800),
          ),
        ),
        pw.Positioned(
          left: 4,
          top: 4,
          child: pw.Transform.rotate(
            angle: -0.8,
            child: pw.Container(width: 12, height: 2.5, color: PdfColors.red800),
          ),
        ),
      ],
    ],
  ),
),

  ],
),

      ),
    );
  }

  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 10),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: PdfColors.black, width: 0.6),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(children: children),
  );
}

// ======================================================
// IMAGEN + PUNTOS DE DAÑO
// ======================================================
class ChecklistPdfUtils {
 static pw.Widget buildDamageImage({
  required Uint8List imageBytes,
  required List<dynamic> points,
  String? titulo,
}) {
  const double boxWidth = 180;
  const double boxHeight = 180;
  const double pointSize = 7;

  // Decodificar imagen para obtener tamaño real
  final decoded = img.decodeImage(imageBytes)!;
  final double imgW = decoded.width.toDouble();
  final double imgH = decoded.height.toDouble();

  // ----------------------------------------------------------
  // 🔥 Cálculo EXACTO de BoxFit.contain (misma fórmula que usa Flutter)
  // ----------------------------------------------------------
  final double scale = math.min(boxWidth / imgW, boxHeight / imgH);
  final double renderW = imgW * scale;
  final double renderH = imgH * scale;

  // Barras laterales / arriba-abajo (offsets)
  final double offsetX = (boxWidth - renderW) / 2;
  final double offsetY = (boxHeight - renderH) / 2;

  final pdfImage = pw.MemoryImage(imageBytes);

  return pw.Column(
    children: [
      if (titulo != null)
        pw.Text(
          titulo,
          style: pw.TextStyle(
              fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
      pw.SizedBox(height: 6),

      pw.Container(
        width: boxWidth,
        height: boxHeight,
        child: pw.Stack(
          children: [
            // Imagen renderizada con el tamaño real del BoxFit.contain
            pw.Positioned(
              left: offsetX,
              top: offsetY,
              child: pw.Image(
                pdfImage,
                width: renderW,
                height: renderH,
              ),
            ),

            // ----------------------------------------------------------
            // 🔥 DIBUJO DE LOS PUNTOS CORRECTAMENTE ESCALADOS Y CENTRADOS
            // ----------------------------------------------------------
            ...(() {
              final normalizedPoints =
                  // ignore: unnecessary_type_check
                  (points is List) ? points : (points as Map).values.toList();

              return normalizedPoints.map<pw.Widget>((p) {
                final double nx = (p["x"] ?? 0).toDouble();
                final double ny = (p["y"] ?? 0).toDouble();

                return pw.Positioned(
                  left: offsetX + nx * renderW - pointSize / 2,
                  top: offsetY + ny * renderH - pointSize / 2,
                  child: pw.Container(
                    width: pointSize,
                    height: pointSize,
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.red,
                      shape: pw.BoxShape.circle,
                    ),
                  ),
                );
              }).toList();
            })(),
          ],
        ),
      ),
    ],
  );
}




  // ======================================================
  // GENERAR PDF
  // ======================================================
 static Future<Uint8List> generatePdf({
  required ChecklistTemplate template,
  required String? patente,
  required String userEmail,
  required Map<String, dynamic> answers,
  required Map<String, dynamic> observations,
  required Map<String, dynamic> textualAnswers,
  required bool hasDents,
  required Map<String, dynamic> damagePoints,
  required String? operatorSignatureUrl,     // 🔥 NUEVO NOMBRE
  required String? supervisorSignatureUrl,   // 🔥 NUEVO
  required dynamic createdAt,
  String? supervisorNombre,
  String? supervisorRut,
  required dynamic validatedAt, // 👈 NUEVO
  required int? kilometraje,



}) async {

  // ------------------------------------------------------
// FECHA DE VALIDACIÓN DEL SUPERVISOR
// ------------------------------------------------------
DateTime? fechaValidacion;

if (validatedAt is Timestamp) {
  fechaValidacion = validatedAt.toDate();
} else if (validatedAt is String) {
  fechaValidacion = DateTime.tryParse(validatedAt);
}

final fechaValidacionStr = fechaValidacion != null
    ? "${fechaValidacion.day.toString().padLeft(2, '0')}-"
      "${fechaValidacion.month.toString().padLeft(2, '0')}-"
      "${fechaValidacion.year} "
      "${fechaValidacion.hour.toString().padLeft(2, '0')}:"
      "${fechaValidacion.minute.toString().padLeft(2, '0')}"
    : "—";



 // ------------------------------------------------------
// FUENTES COMPLETAS ROBOTO
// ------------------------------------------------------
final robotoRegular = pw.Font.ttf(
  await rootBundle.load("assets/fonts/Roboto-Regular.ttf"),
);

final robotoBold = pw.Font.ttf(
  await rootBundle.load("assets/fonts/Roboto-Bold.ttf"),
);

final robotoItalic = pw.Font.ttf(
  await rootBundle.load("assets/fonts/Roboto-Italic.ttf"),
);

final robotoBoldItalic = pw.Font.ttf(
  await rootBundle.load("assets/fonts/Roboto-BoldItalic.ttf"),
);

// ------------------------------------------------------
// TEMA PDF COMPLETO
// ------------------------------------------------------
final pdf = pw.Document(
  theme: pw.ThemeData.withFont(
    base: robotoRegular,
    bold: robotoBold,
    italic: robotoItalic,
    boldItalic: robotoBoldItalic,
  ),
);


    // ------------------------------------------------------
    // DATOS DE OPERADOR
    // ------------------------------------------------------
    final operadorSnap = await FirebaseFirestore.instance
        .collection("operadores")
        .where("email", isEqualTo: userEmail)
        .limit(1)
        .get();

    final operador =
        operadorSnap.docs.isNotEmpty ? operadorSnap.docs.first.data() : {};

    final nombre = operador["nombreCompleto"] ?? "—";
    final cargo = operador["cargo"] ?? "—";
    final area = operador["areaTrabajo"] ?? "—";
    final especialidad = operador["especialidad"] ?? "—";

    // ------------------------------------------------------
    // DATOS DE EQUIPO
    // ------------------------------------------------------
    Map<String, dynamic> equipo = {};

    if (patente != null && patente.trim().isNotEmpty) {
      final eqSnap = await FirebaseFirestore.instance
          .collection("equipos")
          .where("patente", isEqualTo: patente.trim())
          .limit(1)
          .get();

      if (eqSnap.docs.isNotEmpty) equipo = eqSnap.docs.first.data();
    }

    final marca = equipo["marca"] ?? "—";
    final modelo = equipo["modelo"] ?? "—";
    final acreditada = equipo["acreditada"] == true ? "Sí" : "No";
    final kilometrajeStr =
    kilometraje != null ? "${kilometraje.toString()} km" : "—";


    // ------------------------------------------------------
// FIRMAS (OPERADOR + SUPERVISOR)
// ------------------------------------------------------
Uint8List? operatorSignatureBytes;
Uint8List? supervisorSignatureBytes;

Future<Uint8List?> _loadSignature(String? url) async {
  if (url == null || url.isEmpty) return null;
  try {
    final resp = await http.get(Uri.parse(url));
    if (resp.statusCode == 200) return resp.bodyBytes;
  } catch (_) {}
  return null;
}

operatorSignatureBytes = await _loadSignature(operatorSignatureUrl);
supervisorSignatureBytes = await _loadSignature(supervisorSignatureUrl);

   // ------------------------------------------------------
// FECHA REAL DEL CHECKLIST (desde createdAt)
// ------------------------------------------------------
DateTime fecha;

if (createdAt is Timestamp) {
  fecha = createdAt.toDate();
} else if (createdAt is String) {
  fecha = DateTime.tryParse(createdAt) ?? DateTime.now();
} else {
  fecha = DateTime.now();
}

final fechaStr =
    "${fecha.day.toString().padLeft(2, '0')}-"
    "${fecha.month.toString().padLeft(2, '0')}-"
    "${fecha.year} "
    "${fecha.hour.toString().padLeft(2, '0')}:"
    "${fecha.minute.toString().padLeft(2, '0')}";


    // ------------------------------------------------------
    // LOGO
    // ------------------------------------------------------
    final logo = pw.MemoryImage(
      (await rootBundle.load("assets/images/bonatti_logo.jpeg"))
          .buffer
          .asUint8List(),
    );

    // ------------------------------------------------------
    // IMÁGENES VEHÍCULO
    // ------------------------------------------------------
    final imgFront = (await rootBundle.load("assets/camioneta/frente.jpg"))
        .buffer
        .asUint8List();
    final imgBack = (await rootBundle.load("assets/camioneta/trasero.jpg"))
        .buffer
        .asUint8List();
    final imgLeft = (await rootBundle.load("assets/camioneta/izquierda.jpg"))
        .buffer
        .asUint8List();
    final imgRight = (await rootBundle.load("assets/camioneta/derecha.jpg"))
        .buffer
        .asUint8List();

   // ------------------------------------------------------
// ESTADO FINAL DEL CHECKLIST (VERSIÓN CORRECTA)
// ------------------------------------------------------
String estadoFinal = "APTO";

bool hayCriticoMalo = false;
bool hayNoCriticoMalo = false;

for (final section in template.sections) {
  for (final q in section.questions) {
    final ans = (answers[q.id] ?? "").toString().trim().toLowerCase();

    if (ans == "malo") {
      if (q.critical) {
        hayCriticoMalo = true;
      } else {
        hayNoCriticoMalo = true;
      }
    }

    // Observaciones cuentan como "menor issue"
    final obs = observations[q.id];
    if (obs != null && obs.toString().trim().isNotEmpty) {
      hayNoCriticoMalo = true;
    }
  }
}

if (hayCriticoMalo) {
  estadoFinal = "NO APTO"; // 🔴
} else if (hayNoCriticoMalo) {
  estadoFinal = "APTO CON OBSERVACIONES"; // 🟡
} else {
  estadoFinal = "APTO"; // 🟢
}

    // ------------------------------------------------------
    // OBSERVACIONES DETALLADAS
    // ------------------------------------------------------
    final observList = <String>[];
    for (final section in template.sections) {
      for (final q in section.questions) {
        final obs = observations[q.id];
        if (obs != null && obs.toString().trim().isNotEmpty) {
          observList.add("${q.label} — ${obs.toString().trim()}");
        }
      }
    }

    // ------------------------------------------------------
    // ARMAR SECCIONES EN 2 COLUMNAS
    // ------------------------------------------------------
    final sectionBlocks = <pw.Widget>[];
    for (final s in template.sections) {
      sectionBlocks.add(buildSectionBlock(s, answers, observations));
    }

    final left = <pw.Widget>[];
    final right = <pw.Widget>[];

    for (int i = 0; i < sectionBlocks.length; i++) {
      if (i.isEven) {
        left.add(sectionBlocks[i]);
      } else {
        right.add(sectionBlocks[i]);
      }
    }

    // ------------------------------------------------------
    // CREAR PDF
    // ------------------------------------------------------
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.legal,
        margin: const pw.EdgeInsets.all(22),
        build: (context) {
          return [

          // ----------------------------------------------------------
// HEADER + ESTADO FINAL (Título centrado + código de documento)
// ----------------------------------------------------------
pw.Row(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    // LOGO A LA IZQUIERDA
    pw.Container(width: 80, child: pw.Image(logo)),

    pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            template.name,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            "(BSMT-P2416-81-S&SO-53) REV 01",
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    ),

    // FECHA + ESTADO FINAL A LA DERECHA
    pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.end,
  children: [
    pw.Text(
      "Realizado: $fechaStr",
      style: pw.TextStyle(fontSize: 10),
    ),
    pw.Text(
      "Validado: $fechaValidacionStr",
      style: pw.TextStyle(fontSize: 10),
    ),
    pw.SizedBox(height: 4),
    pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: pw.BoxDecoration(
        color: estadoFinal == "APTO"
            ? PdfColors.green400
            : estadoFinal == "NO APTO"
                ? PdfColors.red400
                : PdfColors.orange400,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        estadoFinal,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    ),
  ],
),
  ],
),


            pw.SizedBox(height: 12),

            // ----------------------------------------------------------
            // DATOS OPERADOR + EQUIPO
            // ----------------------------------------------------------
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(6),
                        color: PdfColors.grey300,
                        child: pw.Text(
                          "DATOS DEL OPERADOR",
                          style: pw.TextStyle(
                              fontSize: 12, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 0.8, color: PdfColors.black),
                        ),
                        child: pw.Table(
                          border: pw.TableBorder.symmetric(
                            inside: pw.BorderSide(
                                width: 0.4, color: PdfColors.grey700),
                          ),
                          columnWidths: {
                            0: pw.FlexColumnWidth(1),
                            1: pw.FlexColumnWidth(1),
                          },
                          children: [
                            pw.TableRow(children: [
  _cellLabelValue("Nombre:", nombre),
  _cellLabelValue("Cargo:", cargo),
]),
pw.TableRow(children: [
  _cellLabelValue("Área:", area),
  _cellLabelValue("Especialidad:", especialidad),
]),
             
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(width: 15),

                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Container(
                        width: double.infinity,
                        padding: const pw.EdgeInsets.all(6),
                        color: PdfColors.grey300,
                        child: pw.Text(
                          "DATOS DEL EQUIPO",
                          style: pw.TextStyle(
                              fontSize: 12, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Container(
                        decoration: pw.BoxDecoration(
                          border:
                              pw.Border.all(width: 0.8, color: PdfColors.black),
                        ),
                        child: pw.Table(
                          border: pw.TableBorder.symmetric(
                            inside: pw.BorderSide(
                                width: 0.4, color: PdfColors.grey700),
                          ),
                          columnWidths: {
                            0: pw.FlexColumnWidth(1),
                            1: pw.FlexColumnWidth(1),
                          },
                          children: [
  // FILA 1
  pw.TableRow(children: [
    
    _cellLabelValue("Marca:", marca),
    _cellLabelValue("Modelo:", modelo),
    _cellLabelValue("Patente:", patente ?? '—'),

  ]),

  // FILA 2
  pw.TableRow(children: [
    _cellLabelValue("Acreditado:", acreditada),
    _cellLabelValue("Kilometraje:", kilometrajeStr),
  ]),
  
],

                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 10),

            // ----------------------------------------------------------
            // SECCIONES EN 2 COLUMNAS + GUTTER
            // ----------------------------------------------------------
            pw.Partitions(
              children: [
                pw.Partition(
                  width: PdfPageFormat.legal.availableWidth / 2 - 20,
                  child: pw.Column(children: left),
                ),

                pw.Partition(
                  width: 20, // separación real
                  child: pw.Container(),
                ),

                pw.Partition(
                  width: PdfPageFormat.legal.availableWidth / 2 - 20,
                  child: pw.Column(children: right),
                ),
              ],
            ),


 // ----------------------------------------------------------
// PREGUNTAS TEXTUALES (TEXT QUESTIONS)
// ----------------------------------------------------------
if (template.textQuestions.isNotEmpty) ...[
  pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.all(6),
    color: PdfColors.grey300,
  ),

  pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: List.generate(template.textQuestions.length, (i) {
      final pregunta = template.textQuestions[i];
      final respuesta = textualAnswers["text_$i"]?.toString() ?? "—";


      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8),
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.black, width: 0.5),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              pregunta,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              respuesta.trim().isNotEmpty ? respuesta : "—",
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      );
    }),
  ),

  pw.SizedBox(height: 20),
],


            // ----------------------------------------------------------
            // OBSERVACIONES
            // ----------------------------------------------------------
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(6),
              color: PdfColors.grey300,
              child: pw.Text(
                "OBSERVACIONES",
                style: pw.TextStyle(
                    fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ),

            pw.SizedBox(height: 6),

            observList.isEmpty
    ? pw.Text("Sin observaciones.", style: pw.TextStyle(fontSize: 10))
    : pw.Table(
        border: pw.TableBorder.all(
          width: 0.7,
          color: PdfColors.black,
        ),
        columnWidths: {
          0: pw.FlexColumnWidth(2), // Pregunta
          1: pw.FlexColumnWidth(3), // Observación
        },
        children: [
          // ENCABEZADO
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey300),
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  "Ítem",
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  "Observación",
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          // FILAS DE OBSERVACIONES
          ...observList.map((o) {
            // separar "Pregunta — observación"
            final parts = o.split(" — ");
            final pregunta = parts.first;
            final obs = parts.length > 1 ? parts.last : "";

            return pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    pregunta,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    obs,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            );
          }).toList(),
        ],
      ),


            pw.SizedBox(height: 20),

            // ----------------------------------------------------------
            // DAÑOS DE CARROCERÍA
            // ----------------------------------------------------------
            pw.Text(
              "DAÑOS DE CARROCERÍA",
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),

           pw.Row(
  children: [
    pw.Text(
      "Presenta abolladuras: ",
      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
    ),
    pw.Text(
      hasDents ? "Sí" : "No",
      style: pw.TextStyle(
        fontSize: 11,
        color: hasDents ? PdfColors.red800 : PdfColors.green800,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  ],
),


            if (hasDents)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if ((damagePoints["front"] ?? []).isNotEmpty)
                    buildDamageImage(
                        imageBytes: imgFront,
                        points: damagePoints["front"],
                        titulo: "Frente"),
                  if ((damagePoints["back"] ?? []).isNotEmpty)
                    buildDamageImage(
                        imageBytes: imgBack,
                        points: damagePoints["back"],
                        titulo: "Trasero"),
                ],
              ),

            if (hasDents) pw.SizedBox(height: 12),

            if (hasDents)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if ((damagePoints["left"] ?? []).isNotEmpty)
                    buildDamageImage(
                        imageBytes: imgLeft,
                        points: damagePoints["left"],
                        titulo: "Izquierda"),
                  if ((damagePoints["right"] ?? []).isNotEmpty)
                    buildDamageImage(
                        imageBytes: imgRight,
                        points: damagePoints["right"],
                        titulo: "Derecha"),
                ],
              ),

            pw.SizedBox(height: 20),

// ----------------------------------------------------------
// FIRMAS
// ----------------------------------------------------------
pw.SizedBox(height: 20),

pw.Row(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  children: [

    // =======================
    // FIRMA DEL OPERADOR
    // =======================
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          "FIRMA DEL OPERADOR",
          style: pw.TextStyle(
              fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),

        if (operatorSignatureBytes != null)
          pw.Container(
            width: 200,
            child: pw.Image(pw.MemoryImage(operatorSignatureBytes)),
          )
        else
          pw.Text("Sin firma"),
      ],
    ),

   // =======================
// FIRMA DEL SUPERVISOR
// =======================
pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.center,
  children: [
    pw.Text(
      "FIRMA DEL SUPERVISOR",
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
    pw.SizedBox(height: 8),

    if (supervisorSignatureBytes != null)
      pw.Container(
        width: 200,
        child: pw.Image(pw.MemoryImage(supervisorSignatureBytes)),
      )
    else
      pw.Text("Sin firma"),

    pw.SizedBox(height: 6),   
  ],
),

  ],
),

          ];
        },
      ),
    );

    return pdf.save();
  }
}