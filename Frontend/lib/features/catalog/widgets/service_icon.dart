import 'package:flutter/material.dart';

/// Maps the icon name stored in services.icon to a Material icon.
/// Flutter cannot look icons up by name at runtime, so names an admin may use
/// are listed here; anything unknown falls back to [Icons.handyman].
IconData serviceIcon(String name) => _icons[name] ?? Icons.handyman;

const Map<String, IconData> _icons = {
  'electrical_services': Icons.electrical_services,
  'grid_on': Icons.grid_on,
  'layers': Icons.layers,
  'texture': Icons.texture,
  'construction': Icons.construction,
  'view_quilt': Icons.view_quilt,
  'bathtub': Icons.bathtub,
  'apartment': Icons.apartment,
  'hardware': Icons.hardware,
  'foundation': Icons.foundation,
  'door_front': Icons.door_front_door,
  'door_front_door': Icons.door_front_door,
  'window': Icons.window,
  'cleaning_services': Icons.cleaning_services,
  'home_repair_service': Icons.home_repair_service,
  'ac_unit': Icons.ac_unit,
  'yard': Icons.yard,
  'grass': Icons.grass,
  'home_work': Icons.home_work,
  'handyman': Icons.handyman,
  'plumbing': Icons.plumbing,
  'roofing': Icons.roofing,
  'carpenter': Icons.carpenter,
  'build': Icons.build,
  'house': Icons.house,
};
