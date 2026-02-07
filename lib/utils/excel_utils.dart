import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:inventario_app/presentation/plotter/plotter_job.dart';

class ExcelUtils {
  static Future<Uint8List> generateExcelReporte(
    List<PlotterJob> jobs,
  ) async {
    final excel = Excel.createExcel();

    // --------------------------------------------------
    // AGRUPAR POR MES (YYYY-MM)
    // --------------------------------------------------
    final Map<String, List<PlotterJob>> porMes = {};

    for (final job in jobs) {
      final key =
          "${job.fecha.year}-${job.fecha.month.toString().padLeft(2, '0')}";
      porMes.putIfAbsent(key, () => []).add(job);
    }

    // --------------------------------------------------
    // CREAR UNA HOJA POR MES
    // --------------------------------------------------
    porMes.forEach((mes, lista) {
      final Sheet sheet = excel[mes];

      // --------------------------------------------------
      // ENCABEZADOS
      // --------------------------------------------------
      final headers = [
        "Fecha",
        "Departamento",
        "Solicitante",
        "Aprob. Admin Contrato",
        "Aprob. Jefe Administrativo",
        "Señalética",
        "Cantidad",
        "Ancho (cm)",
        "Alto (cm)",
        "Tipo",
        "Área (m²)",
      ];

      for (int col = 0; col < headers.length; col++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: col,
                rowIndex: 0,
              ),
            )
            .value = TextCellValue(headers[col]);
      }

      // --------------------------------------------------
      // FILAS
      // --------------------------------------------------
      int row = 1;

      for (final job in lista) {
        final fecha =
            "${job.fecha.day}/${job.fecha.month}/${job.fecha.year}";

        for (final item in job.items) {
          final areaM2 =
              (item.anchoCm / 100) * (item.altoCm / 100) * item.cantidad;

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 0,
                rowIndex: row,
              ))
              .value = TextCellValue(fecha);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 1,
                rowIndex: row,
              ))
              .value = TextCellValue(job.departamento);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 2,
                rowIndex: row,
              ))
              .value = TextCellValue(job.solicitante);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 3,
                rowIndex: row,
              ))
              .value = TextCellValue(
                job.aprobadoAdminContrato ? "Sí" : "No",
              );

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 4,
                rowIndex: row,
              ))
              .value = TextCellValue(
                job.aprobadoJefeAdministrativo ? "Sí" : "No",
              );

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 5,
                rowIndex: row,
              ))
              .value = TextCellValue(item.nombre);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 6,
                rowIndex: row,
              ))
              .value = IntCellValue(item.cantidad);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 7,
                rowIndex: row,
              ))
              .value = DoubleCellValue(item.anchoCm);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 8,
                rowIndex: row,
              ))
              .value = DoubleCellValue(item.altoCm);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 9,
                rowIndex: row,
              ))
              .value = TextCellValue(item.tipo);

          sheet
              .cell(CellIndex.indexByColumnRow(
                columnIndex: 10,
                rowIndex: row,
              ))
              .value = DoubleCellValue(
                double.parse(areaM2.toStringAsFixed(3)),
              );

          row++;
        }
      }
    });

    final bytes = excel.encode();
if (bytes == null) {
  throw Exception("No se pudo generar el Excel (sin datos)");
}
return Uint8List.fromList(bytes);
  }
}
