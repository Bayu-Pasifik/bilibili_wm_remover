import 'wm_region.dart';

/// Susunan kotak watermark yang disimpan pengguna dengan nama.
class WmPreset {
  const WmPreset(this.name, this.regions);

  final String name;
  final List<WmRegion> regions;

  /// `null` jika data rusak.
  static WmPreset? fromJson(Object? json) {
    if (json case {'name': final String name, 'regions': final List list}) {
      final regions = [for (final item in list) ?WmRegion.fromJson(item)];
      if (name.isNotEmpty && regions.isNotEmpty) return WmPreset(name, regions);
    }
    return null;
  }

  Map<String, Object> toJson() => {
    'name': name,
    'regions': [for (final r in regions) r.toJson()],
  };
}
