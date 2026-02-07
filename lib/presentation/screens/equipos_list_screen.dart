// lib/presentation/screens/equipos_list_screen.dart
import 'package:flutter/material.dart';

import '../../app_routes.dart';
import '../../managers/equipos_manager.dart';
import '../../models/equipo.dart';
import '../../utils/equipo_icons.dart';
import 'package:inventario_app/presentation/screens/equipo_details_screen.dart';



class EquiposListScreen extends StatefulWidget {
  const EquiposListScreen({super.key});

  @override
  State<EquiposListScreen> createState() => _EquiposListScreenState();
}

class _EquiposListScreenState extends State<EquiposListScreen> {
  final equiposManager = EquiposManager();

  String? _filtroTipo;
  String? _filtroEstado;
  String _search = '';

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

  static const List<String> _estados = [
    'operativo',
    'en_mantencion',
    'fuera_servicio',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipos')),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: StreamBuilder<List<Equipo>>(
              stream: equiposManager.watchEquipos(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var equipos = snapshot.data!;

                // FILTRO POR TIPO
                if (_filtroTipo != null) {
                  equipos = equipos.where((e) => e.tipo == _filtroTipo).toList();
                }

                // FILTRO POR ESTADO
                if (_filtroEstado != null) {
                  equipos =
                      equipos.where((e) => e.estado == _filtroEstado).toList();
                }

                // BUSCADOR EN VIVO
                if (_search.isNotEmpty) {
                  final s = _search.toLowerCase();
                  equipos = equipos.where((e) {
                    return e.tipo.toLowerCase().contains(s) ||
                        e.marca.toLowerCase().contains(s) ||
                        e.modelo.toLowerCase().contains(s) ||
                        (e.patente?.toLowerCase().contains(s) ?? false);
                  }).toList();
                }

                if (equipos.isEmpty) {
                  return const Center(child: Text('No hay equipos que coincidan.'));
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        'Mostrando ${equipos.length} equipos',
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: equipos.length,
                        itemBuilder: (context, index) {
                          final e = equipos[index];
                          return _buildItem(context, e);
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pushNamed(context, AppRoutes.nuevoEquipo);
        },
        icon: const Icon(Icons.add),
        label: const Text('Nuevo equipo'),
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          // BUSCADOR
          TextField(
            decoration: InputDecoration(
              hintText: 'Buscar por marca, modelo o patente…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              // FILTRO TIPO
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _filtroTipo,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Todos'),
                    ),
                    ..._vehicleTypes.map(
                      (t) => DropdownMenuItem(value: t, child: Text(t)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _filtroTipo = v),
                ),
              ),

              const SizedBox(width: 12),

              // FILTRO ESTADO
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _filtroEstado,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Todos'),
                    ),
                    ..._estados.map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(_estadoLabel(t)),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _filtroEstado = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, Equipo e) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: Center(
            child: buildTipoIcon(e.tipo, size: 32),
          ),
        ),
        title: Text('${e.tipo} - ${e.marca} ${e.modelo}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (e.patente != null) Text('Patente: ${e.patente}'),
            if (e.proveedor != null) Text('Proveedor: ${e.proveedor}'),
            Text('Estado: ${_estadoLabel(e.estado)}'),
            if (e.revisionTecnica != null)
              Text('Rev. técnica: ${_formatDate(e.revisionTecnica)}'),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EquipoDetailsScreen(equipo: e),
            ),
          );
        },
      ),
    );
  }

  String _estadoLabel(String estado) {
    switch (estado) {
      case 'operativo':
        return 'Operativo';
      case 'en_mantencion':
        return 'En mantención';
      case 'fuera_servicio':
        return 'Fuera de servicio';
      default:
        return estado;
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }
}
