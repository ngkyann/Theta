import 'dart:typed_data';

class InstalledApp {
  const InstalledApp({
    required this.name,
    required this.packageName,
    this.icon,
  });

  final String name;
  final String packageName;
  final Uint8List? icon;

  factory InstalledApp.fromMap(Map<dynamic, dynamic> map) => InstalledApp(
        name: map['name'] as String? ?? 'Unknown app',
        packageName: map['packageName'] as String? ?? '',
        icon: map['icon'] as Uint8List?,
      );
}
