import 'dart:io';

import 'package:flutter/material.dart';
import 'package:inventario_app/presentation/plotter/plotter_job.dart';
import 'package:inventario_app/presentation/plotter/plotter_jobs_manager.dart';
import 'package:inventario_app/presentation/plotter/plotter_jobs_screen.dart';
import 'package:inventario_app/presentation/plotter/senaleticas_manager.dart';
import 'package:inventario_app/utils/pdf_utils.dart';
import 'package:inventario_app/utils/excel_utils.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

class PlotterJobsListScreen extends StatefulWidget {
  const PlotterJobsListScreen({super.key});

  @override
  State<PlotterJobsListScreen> createState() => _PlotterJobsListScreenState();
}

class _PlotterJobsListScreenState extends State<PlotterJobsListScreen> {
  final manager = PlotterJobsManager();

  String _searchQuery = "";
  DateTimeRange? rango;

  /// lista final filtrada (base para PDF / Excel)
  List<PlotterJob> _lastFilteredJobs = [];

  /// cache local de imágenes de señaléticas
  final Map<String, String?> _senaleticasCache = {};

  // =============================
  // Utils
  // =============================
  String _formatDate(DateTime dt) {
    return "${dt.day.toString().padLeft(2, '0')}/"
        "${dt.month.toString().padLeft(2, '0')}/"
        "${dt.year}";
  }

  // =============================
  // Imagen real señalética (cache)
  // =============================
  Future<String?> _loadRealImage(String senaleticaId) async {
    if (_senaleticasCache.containsKey(senaleticaId)) {
      return _senaleticasCache[senaleticaId];
    }

    final s = await SenaleticasManager().getSenaleticaById(senaleticaId);
    _senaleticasCache[senaleticaId] = s.imagenUrl;
    return s.imagenUrl;
  }

  // =============================
  // Visor imagen grande
  // =============================
  void _verImagen(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text("Foto")),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(url),
            ),
          ),
        ),
      ),
    );
  }

  // =============================
  // Dialogo reporte PDF
  // =============================
  Future<void> _mostrarDialogoReporte() async {
    final departamentos = _lastFilteredJobs
        .map((e) => e.departamento)
        .toSet()
        .toList()
      ..sort();

    final seleccionados = <String>{};

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Generar reporte por departamento"),
              content: SizedBox(
                width: 400,
                height: 450,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDateRangeSelector(setState),
                      const Divider(),
                      const Text(
                        "Departamentos",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () =>
                                setState(() => seleccionados.addAll(departamentos)),
                            child: const Text("Seleccionar todos"),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => seleccionados.clear()),
                            child: const Text("Limpiar"),
                          ),
                        ],
                      ),
                      ...departamentos.map(
                        (d) => CheckboxListTile(
                          dense: true,
                          title: Text(d),
                          value: seleccionados.contains(d),
                          onChanged: (v) {
                            setState(() {
                              v == true
                                  ? seleccionados.add(d)
                                  : seleccionados.remove(d);
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancelar"),
                ),
                ElevatedButton(
                  child: const Text("Generar"),
                  onPressed: () {
                    if (rango == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Selecciona un rango de fechas")),
                      );
                      return;
                    }
                    if (seleccionados.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                "Selecciona al menos un departamento")),
                      );
                      return;
                    }

                    Navigator.pop(context, {
                      "desde": rango!.start,
                      "hasta": rango!.end,
                      "departamentos": seleccionados.toList(),
                    });
                  },
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;

    final desde = result["desde"] as DateTime;
    final hasta = result["hasta"] as DateTime;
    final departamentosSeleccionados =
    result["departamentos"] as List<String>;


    final filtered = _lastFilteredJobs.where((job) {
      final f = DateTime(job.fecha.year, job.fecha.month, job.fecha.day);
      return f.isAfter(desde.subtract(const Duration(days: 1))) &&
          f.isBefore(hasta.add(const Duration(days: 1)));
    }).toList();

    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No hay solicitudes en ese rango")),
      );
      return;
    }

    final pdfBytes = await PdfUtils.generateReporteDepartamentosPdf(
  jobs: filtered,
  desde: desde,
  hasta: hasta,
  departamentosSeleccionados: departamentosSeleccionados,
);


    final dir = await getTemporaryDirectory();
    final path = "${dir.path}/reporte_departamentos.pdf";
    await File(path).writeAsBytes(pdfBytes);
    await OpenFilex.open(path);
  }

  // =============================
  // Excel
  // =============================
  Future<void> _generarExcel() async {
    if (_lastFilteredJobs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No hay datos para exportar")),
      );
      return;
    }

    final excelData =
        await ExcelUtils.generateExcelReporte(_lastFilteredJobs);

    final dir = await getTemporaryDirectory();
    final path = "${dir.path}/reporte_plotter.xlsx";
    await File(path).writeAsBytes(excelData);
    await OpenFilex.open(path);
  }

  // =============================
  // UI
  // =============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Solicitudes Plotter"),
        actions: [
          IconButton(
            tooltip: "Reporte PDF por departamento",
            icon: const Icon(Icons.table_chart),
            onPressed: _mostrarDialogoReporte,
          ),
          IconButton(
            tooltip: "Exportar Excel",
            icon: const Icon(Icons.grid_on),
            onPressed: _generarExcel,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PlotterJobsScreen()),
          );
        },
      ),
      body: Column(
        children: [
          // buscador
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: const InputDecoration(
                labelText: "Buscar por depto / solicitante / señalética",
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) =>
                  setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<PlotterJob>>(
              stream: manager.jobsStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var jobs = snapshot.data!;

                if (_searchQuery.isNotEmpty) {
                  jobs = jobs.where((j) {
                    final items =
                        j.items.map((i) => i.nombre.toLowerCase()).join(" ");
                    return j.departamento
                            .toLowerCase()
                            .contains(_searchQuery) ||
                        j.solicitante
                            .toLowerCase()
                            .contains(_searchQuery) ||
                        items.contains(_searchQuery);
                  }).toList();
                }

                _lastFilteredJobs = jobs;

                if (jobs.isEmpty) {
                  return const Center(child: Text("No hay solicitudes"));
                }

                return ListView.separated(
                  itemCount: jobs.length,
                  separatorBuilder: (_, __) => const Divider(height: 0),
                  itemBuilder: (context, index) {
                    final job = jobs[index];

                    return ExpansionTile(
                      leading: job.solicitudFotoUrl != null
                          ? GestureDetector(
                              onTap: () =>
                                  _verImagen(job.solicitudFotoUrl!),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  job.solicitudFotoUrl!,
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            )
                          : const Icon(Icons.image_not_supported, size: 40),
                      title: Text(
                        "${job.departamento} – ${_formatDate(job.fecha)}",
                        style:
                            const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text("Solicita: ${job.solicitante}"),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlotterJobsScreen(job: job),
                            ),
                          );
                        },
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: job.items.map((item) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    FutureBuilder<String?>(
                                      future: _loadRealImage(
                                          item.senaleticaId),
                                      builder: (_, snap) {
                                        if (!snap.hasData) {
                                          return Container(
                                            width: 40,
                                            height: 40,
                                            color: Colors.grey.shade300,
                                          );
                                        }
                                        return ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: Image.network(
                                            snap.data!,
                                            width: 40,
                                            height: 40,
                                            fit: BoxFit.cover,
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(item.nombre)),
                                    Text(
                                      "x${item.cantidad}",
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeSelector(StateSetter setState) {
    return TextButton.icon(
      icon: const Icon(Icons.date_range),
      label: Text(
        rango == null
            ? "Seleccionar rango de fechas"
            : "${_formatDate(rango!.start)} → ${_formatDate(rango!.end)}",
      ),
      onPressed: () async {
        final r = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          initialDateRange: rango,
        );
        if (r != null) {
          setState(() => rango = r);
        }
      },
    );
  }
}
