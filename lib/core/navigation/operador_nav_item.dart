import 'package:flutter/material.dart';

/// Las 10 pestañas operativas del Asesor de Negocios en orden rígido del curso.
enum OperadorNavItem {
  cartera(
    tabIndex: 0,
    modulo: 'M1',
    label: 'Cartera',
    icon: Icons.assignment_ind_rounded,
    subtitle: 'Clientes asignados del día',
  ),
  ruta(
    tabIndex: 1,
    modulo: 'M2',
    label: 'Ruta',
    icon: Icons.map_rounded,
    subtitle: 'Geolocalización y optimización',
  ),
  fichaCliente(
    tabIndex: 2,
    modulo: 'M3',
    label: 'Ficha Cliente',
    icon: Icons.person_search_rounded,
    subtitle: 'Información centralizada',
  ),
  preevaluacion(
    tabIndex: 3,
    modulo: 'M4',
    label: 'Pre-evaluación',
    icon: Icons.fact_check_rounded,
    subtitle: 'Filtro rápido de prospección',
  ),
  clienteDesertor(
    tabIndex: 4,
    modulo: 'M4',
    label: 'Cliente Desertor',
    icon: Icons.person_off_rounded,
    subtitle: 'Recuperación de inactivos',
  ),
  solicitud(
    tabIndex: 5,
    modulo: 'M5',
    label: 'Solicitud',
    icon: Icons.description_rounded,
    subtitle: 'Formulario formal de crédito',
  ),
  simulador(
    tabIndex: 6,
    modulo: 'M5',
    label: 'Simulador',
    icon: Icons.calculate_rounded,
    subtitle: 'Calculadora financiera',
  ),
  misSolicitudes(
    tabIndex: 7,
    modulo: 'M8/M9',
    label: 'Mis Solicitudes',
    icon: Icons.folder_shared_rounded,
    subtitle: 'Control de expedientes',
  ),
  campanas(
    tabIndex: 8,
    modulo: 'M4',
    label: 'Campañas',
    icon: Icons.campaign_rounded,
    subtitle: 'Ofertas vigentes del mes',
  ),
  documentos(
    tabIndex: 9,
    modulo: 'M6',
    label: 'Documentos',
    icon: Icons.folder_copy_rounded,
    subtitle: 'Checklist del expediente',
  );

  const OperadorNavItem({
    required this.tabIndex,
    required this.modulo,
    required this.label,
    required this.icon,
    required this.subtitle,
  });

  final int tabIndex;
  final String modulo;
  final String label;
  final IconData icon;
  final String subtitle;

  static const List<OperadorNavItem> ordered = [
    cartera,
    ruta,
    fichaCliente,
    preevaluacion,
    clienteDesertor,
    solicitud,
    simulador,
    misSolicitudes,
    campanas,
    documentos,
  ];

  static OperadorNavItem fromIndex(int index) =>
      ordered.firstWhere((item) => item.tabIndex == index);
}
