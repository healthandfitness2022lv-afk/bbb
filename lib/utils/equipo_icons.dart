// lib/utils/equipo_icons.dart
import 'package:flutter/material.dart';

/// Normaliza un texto removiendo tildes y convirtiendo a lowercase
String normalize(String value) {
  return value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u');
}

/// Mapa completo de tipos → iconos
/// IMPORTANTE: Los nombres de archivo deben existir EXACTAMENTE igual.
const Map<String, String> assetsMap = {
  'sprinter': 'assets/iconos/sprinter.png',
  'camioneta': 'assets/iconos/camioneta.png',
  'retroexcavadora': 'assets/iconos/retroexcavadora.png',

  'camion aljibe': 'assets/iconos/camion_aljibe.png',
  'camion pluma': 'assets/iconos/camion_pluma.png',
  'camion tolva': 'assets/iconos/camion_tolva.png',

  'camion 3/4 plano': 'assets/iconos/camion_3_4_plano.png',
  'camion 3/4 cerrado': 'assets/iconos/camion_3_4_cerrado.jpg',

  'grua telescopica': 'assets/iconos/grua_telescopica.png',
  'manlift': 'assets/iconos/plataforma_elevadora.png',
  'grua horquilla': 'assets/iconos/grua_horquilla.png',

  'cama baja': 'assets/iconos/cama_baja.png',
  'grua sobre camion': 'assets/iconos/grua_sobre_camion.jpg',
  'rampla': 'assets/iconos/rampla.png',

  'tracto camion pluma': 'assets/iconos/tracto_camion_pluma.jpg',
  'tracto camion': 'assets/iconos/tracto_camion.png',
};

/// Retorna el asset correcto según el tipo de equipo
String assetForTipo(String tipo) {
  final key = normalize(tipo.trim());
  return assetsMap[key] ?? '';
}

/// Construye el ícono para mostrar en la lista
Widget buildTipoIcon(String tipo, {double size = 40}) {
  final asset = assetForTipo(tipo);

  if (asset.isNotEmpty) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.help_outline, size: 40, color: Colors.grey),
    );
  }

  return const Icon(Icons.directions_car, size: 40, color: Colors.grey);
}
