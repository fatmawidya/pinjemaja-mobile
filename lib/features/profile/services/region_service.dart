import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';

class Region {
  const Region(this.id, this.name);
  final String id;
  final String name;
}

class RegionNames {
  const RegionNames({
    this.province = '',
    this.city = '',
    this.district = '',
    this.subdistrict = '',
  });
  final String province;
  final String city;
  final String district;
  final String subdistrict;
}

/// "DKI JAKARTA" -> "DKI Jakarta", "KAB. BOGOR" -> "Kab. Bogor"
String prettyRegion(String raw) {
  const keepUpper = {'DKI', 'DI', 'NTB', 'NTT'};
  return raw
      .trim()
      .toLowerCase()
      .split(' ')
      .map((w) {
        if (w.isEmpty) return w;
        final up = w.toUpperCase();
        if (keepUpper.contains(up)) return up;
        return w[0].toUpperCase() + w.substring(1);
      })
      .join(' ');
}

class RegionService {
  static const _base = 'https://emsifa.github.io/api-wilayah-indonesia/api';
  static List<Region>? _provincesCache;

  Future<List<Region>> provinces() async =>
      _provincesCache ??= await _fetch('$_base/provinces.json');

  Future<List<Region>> regencies(String provinceId) =>
      _fetch('$_base/regencies/$provinceId.json');

  Future<List<Region>> districts(String regencyId) =>
      _fetch('$_base/districts/$regencyId.json');

  Future<List<Region>> villages(String districtId) =>
      _fetch('$_base/villages/$districtId.json');

  Future<List<Region>> _fetch(String url) async {
    try {
      final res =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) throw Exception('status ${res.statusCode}');
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      return list
          .map((e) => Region('${e['id']}', '${e['name']}'))
          .toList(growable: false);
    } catch (_) {
      throw ApiException('Gagal memuat data wilayah. Periksa koneksimu.');
    }
  }
}