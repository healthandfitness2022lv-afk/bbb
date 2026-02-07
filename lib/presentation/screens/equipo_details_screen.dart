import 'package:flutter/material.dart';
import 'package:inventario_app/models/equipo.dart';
import 'package:inventario_app/utils/equipo_icons.dart';
import 'package:inventario_app/presentation/screens/nuevo_equipo_screen.dart';

class EquipoDetailsScreen extends StatelessWidget {
  final Equipo equipo;

  const EquipoDetailsScreen({
    super.key,
    required this.equipo,
  });

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  Color _estadoColor(String estado) {
    switch (estado) {
      case 'operativo':
        return Colors.green;
      case 'en_mantencion':
        return Colors.orange;
      case 'fuera_servicio':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        '${equipo.tipo} - ${equipo.marca} ${equipo.modelo}'.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(title.isEmpty ? 'Detalle de equipo' : title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Icono grande + estado
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(
                      color: Colors.grey.shade300,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: buildTipoIcon(equipo.tipo, size: 42),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        equipo.tipo,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${equipo.marca} ${equipo.modelo}',
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Chip(
                          label: Text(
                            equipo.estado == 'operativo'
                                ? 'Operativo'
                                : equipo.estado == 'en_mantencion'
                                    ? 'En mantención'
                                    : equipo.estado == 'fuera_servicio'
                                        ? 'Fuera de servicio'
                                        : equipo.estado,
                          ),
                          backgroundColor:
                              _estadoColor(equipo.estado).withOpacity(0.1),
                          labelStyle: TextStyle(
                            color: _estadoColor(equipo.estado),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Imagen de Cloudinary (por ahora solo URL)
            if (equipo.fotoUrl != null && equipo.fotoUrl!.isNotEmpty)
              Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    equipo.fotoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: Icon(Icons.broken_image, size: 40),
                      ),
                    ),
                  ),
                ),
              )
            else
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SizedBox(
                  height: 150,
                  child: Center(
                    child: Text(
                      'Sin imagen del equipo\n(luego la subimos a Cloudinary)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // Datos generales
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _infoRow('Patente', equipo.patente ?? '-'),
                    _infoRow('Marca', equipo.marca),
                    _infoRow('Modelo', equipo.modelo),
                    _infoRow(
                      'Año',
                      equipo.anio?.toString() ?? '-',
                    ),
                    _infoRow('Proveedor', equipo.proveedor ?? '-'),
                    _infoRow('Seguro', equipo.seguro ?? '-'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Fechas
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _infoRow(
                      'Revisión técnica',
                      _formatDate(equipo.revisionTecnica),
                    ),
                    _infoRow(
                      'Acreditación (fecha)',
                      _formatDate(equipo.acreditacionFecha),
                    ),
                    _infoRow(
                      'Acreditación (venc.)',
                      _formatDate(equipo.acreditacionVencimiento),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Botón editar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NuevoEquipoScreen(equipo: equipo),
                    ),
                  );
                  // después de editar, volvemos al listado
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.edit),
                label: const Text('Editar equipo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}
