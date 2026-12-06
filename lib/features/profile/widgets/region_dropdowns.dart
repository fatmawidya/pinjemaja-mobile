import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/core/widgets/app_input.dart';
import 'package:pinjem_aja_mobile/features/profile/services/region_service.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;

/// Empat dropdown bertingkat. [onChanged] hanya dipanggil saat pengguna
/// mengubah pilihan (bukan saat memuat data awal).
class RegionDropdowns extends StatefulWidget {
  const RegionDropdowns({
    super.key,
    required this.initialProvince,
    required this.initialCity,
    required this.initialDistrict,
    required this.initialSubdistrict,
    required this.onChanged,
  });

  final String initialProvince;
  final String initialCity;
  final String initialDistrict;
  final String initialSubdistrict;
  final ValueChanged<RegionNames> onChanged;

  @override
  State<RegionDropdowns> createState() => _RegionDropdownsState();
}

class _RegionDropdownsState extends State<RegionDropdowns> {
  final _service = RegionService();

  List<Region> _provinces = [], _cities = [], _districts = [], _villages = [];
  Region? _selProv, _selCity, _selDist, _selVill;
  int? _loadingLevel; // 0=provinsi, 1=kota, 2=kecamatan, 3=kelurahan
  String? _error;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Region? _match(List<Region> list, String name) {
    final n = name.trim().toLowerCase();
    if (n.isEmpty) return null;
    for (final r in list) {
      if (r.name.trim().toLowerCase() == n) return r;
    }
    return null;
  }

  Future<void> _loadInitial() async {
    final g = ++_gen;
    setState(() {
      _loadingLevel = 0;
      _error = null;
    });
    try {
      final provinces = await _service.provinces();
      if (g != _gen || !mounted) return;
      final prov = _match(provinces, widget.initialProvince);
      var cities = <Region>[], districts = <Region>[], villages = <Region>[];
      Region? city, dist, vill;
      if (prov != null) {
        cities = await _service.regencies(prov.id);
        if (g != _gen || !mounted) return;
        city = _match(cities, widget.initialCity);
        if (city != null) {
          districts = await _service.districts(city.id);
          if (g != _gen || !mounted) return;
          dist = _match(districts, widget.initialDistrict);
          if (dist != null) {
            villages = await _service.villages(dist.id);
            if (g != _gen || !mounted) return;
            vill = _match(villages, widget.initialSubdistrict);
          }
        }
      }
      setState(() {
        _provinces = provinces;
        _selProv = prov;
        _cities = cities;
        _selCity = city;
        _districts = districts;
        _selDist = dist;
        _villages = villages;
        _selVill = vill;
        _loadingLevel = null;
      });
    } on ApiException catch (e) {
      if (g != _gen || !mounted) return;
      setState(() {
        _error = e.message;
        _loadingLevel = null;
      });
    }
  }

  void _emit() {
    widget.onChanged(RegionNames(
      province: _selProv == null ? '' : prettyRegion(_selProv!.name),
      city: _selCity == null ? '' : prettyRegion(_selCity!.name),
      district: _selDist == null ? '' : prettyRegion(_selDist!.name),
      subdistrict: _selVill == null ? '' : prettyRegion(_selVill!.name),
    ));
  }

  Future<void> _pickProvince(Region? r) async {
    final g = ++_gen;
    setState(() {
      _selProv = r;
      _selCity = _selDist = _selVill = null;
      _cities = _districts = _villages = [];
      _error = null;
      _loadingLevel = r == null ? null : 1;
    });
    _emit();
    if (r == null) return;
    await _loadLevel(g, () => _service.regencies(r.id), (l) => _cities = l);
  }

  Future<void> _pickCity(Region? r) async {
    final g = ++_gen;
    setState(() {
      _selCity = r;
      _selDist = _selVill = null;
      _districts = _villages = [];
      _error = null;
      _loadingLevel = r == null ? null : 2;
    });
    _emit();
    if (r == null) return;
    await _loadLevel(g, () => _service.districts(r.id), (l) => _districts = l);
  }

  Future<void> _pickDistrict(Region? r) async {
    final g = ++_gen;
    setState(() {
      _selDist = r;
      _selVill = null;
      _villages = [];
      _error = null;
      _loadingLevel = r == null ? null : 3;
    });
    _emit();
    if (r == null) return;
    await _loadLevel(g, () => _service.villages(r.id), (l) => _villages = l);
  }

  void _pickVillage(Region? r) {
    setState(() => _selVill = r);
    _emit();
  }

  Future<void> _loadLevel(
    int g,
    Future<List<Region>> Function() fetch,
    void Function(List<Region>) assign,
  ) async {
    try {
      final list = await fetch();
      if (g != _gen || !mounted) return;
      assign(list);
    } on ApiException catch (e) {
      if (g != _gen || !mounted) return;
      _error = e.message;
    }
    if (g == _gen && mounted) setState(() => _loadingLevel = null);
  }

  Widget _dropdown({
    required String label,
    required List<Region> items,
    required Region? selected,
    required ValueChanged<Region?> onChanged,
    required int level,
    required bool enabled,
  }) {
    final loading = _loadingLevel == level;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        DropdownButtonFormField<String>(
          // key memaksa dropdown dibangun ulang saat daftar/pilihan berubah
          key: ValueKey('$label-${selected?.id}-${items.length}'),
          isExpanded: true,
          initialValue: selected?.id,
          decoration: appInputDecoration(loading ? 'Memuat...' : 'Pilih'),
          items: [
            for (final r in items)
              DropdownMenuItem(
                value: r.id,
                child: Text(prettyRegion(r.name), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (enabled && !loading)
              ? (id) => onChanged(
                    id == null ? null : items.firstWhere((r) => r.id == id),
                  )
              : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loadingLevel != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _dropdown(
                label: 'Provinsi',
                items: _provinces,
                selected: _selProv,
                onChanged: _pickProvince,
                level: 0,
                enabled: _provinces.isNotEmpty,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _dropdown(
                label: 'Kota / Kabupaten',
                items: _cities,
                selected: _selCity,
                onChanged: _pickCity,
                level: 1,
                enabled: _selProv != null,
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _dropdown(
                label: 'Kecamatan',
                items: _districts,
                selected: _selDist,
                onChanged: _pickDistrict,
                level: 2,
                enabled: _selCity != null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _dropdown(
                label: 'Kelurahan',
                items: _villages,
                selected: _selVill,
                onChanged: _pickVillage,
                level: 3,
                enabled: _selDist != null,
              ),
            ),
          ],
        ),
        if (busy)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.danger)),
                ),
                TextButton(
                    onPressed: _loadInitial, child: const Text('Coba lagi')),
              ],
            ),
          ),
        if (widget.initialProvince.isNotEmpty && _selProv == null && !busy && _error == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Wilayah tersimpan: ${widget.initialProvince}, ${widget.initialCity}. '
              'Pilih ulang jika ingin mengubah.',
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
      ],
    );
  }
}
