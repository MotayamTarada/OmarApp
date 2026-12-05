import 'package:flutter/material.dart';

/// Maps the icon name stored in services.icon to a Material icon.
/// Flutter cannot look icons up by name at runtime, so names an admin may use
/// are listed here; anything unknown falls back to [Icons.handyman_rounded].
/// All icons are the rounded set; none shows a paint roller or brush, because
/// BROVIAL does not offer painting.
IconData serviceIcon(String name) => _icons[name] ?? Icons.handyman_rounded;

const Map<String, IconData> _icons = {
  'electrical_services': Icons.electrical_services_rounded,
  'grid_on': Icons.grid_on_rounded,
  'layers': Icons.layers_rounded,
  'texture': Icons.texture_rounded,
  'construction': Icons.construction_rounded,
  'view_quilt': Icons.view_quilt_rounded,
  'bathtub': Icons.bathtub_rounded,
  'apartment': Icons.apartment_rounded,
  'hardware': Icons.hardware_rounded,
  'foundation': Icons.foundation_rounded,
  'door_front': Icons.door_front_door_rounded,
  'door_front_door': Icons.door_front_door_rounded,
  'window': Icons.window_rounded,
  // Spray bottle, not the brush icon: it must never read as painting.
  'cleaning_services': Icons.sanitizer_rounded,
  'home_repair_service': Icons.home_repair_service_rounded,
  'ac_unit': Icons.ac_unit_rounded,
  'yard': Icons.yard_rounded,
  'grass': Icons.grass_rounded,
  'home_work': Icons.home_work_rounded,
  'handyman': Icons.handyman_rounded,
  'plumbing': Icons.plumbing_rounded,
  'roofing': Icons.roofing_rounded,
  'carpenter': Icons.carpenter_rounded,
  'build': Icons.build_rounded,
  'house': Icons.house_rounded,
};
