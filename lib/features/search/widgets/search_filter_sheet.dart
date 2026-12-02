import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pinjem_aja_mobile/main.dart';

import '../models/search_filter.dart';

const Color _dangerColor = Color(0xFFC81414);

class SearchFilterSheet extends StatefulWidget {
  final SearchFilter initialFilter;
  final List<FilterOption> categories;
  final List<FilterOption> conditions;
  final List<String> locations;
  final String? userCity;

  const SearchFilterSheet({
    super.key,
    required this.initialFilter,
    required this.categories,
    required this.conditions,
    required this.locations,
    this.userCity,
  });

  static Future<SearchFilter?> show(
    BuildContext context, {
    required SearchFilter initialFilter,
    required List<FilterOption> categories,
    required List<FilterOption> conditions,
    required List<String> locations,
    String? userCity,
  }) {
    return showModalBottomSheet<SearchFilter>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 520),
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SearchFilterSheet(
        initialFilter: initialFilter,
        categories: categories,
        conditions: conditions,
        locations: locations,
        userCity: userCity,
      ),
    );
  }

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late String _sort;
  late Set<String> _selectedCategories;
  late Set<String> _selectedLocations;
  late Set<String> _selectedConditions;
  late bool _nearbyOnly;
  late TextEditingController _customLocationController;
  late TextEditingController _minPriceController;
  late TextEditingController _maxPriceController;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    final f = widget.initialFilter;
    _sort = f.sort;
    _selectedCategories = f.categories.toSet();
    _selectedLocations = f.locations.toSet();
    _selectedConditions = f.conditions.toSet();
    _nearbyOnly = f.nearbyOnly;
    _customLocationController = TextEditingController(text: f.customLocation);
    _minPriceController =
        TextEditingController(text: f.minPrice?.toString() ?? '');
    _maxPriceController =
        TextEditingController(text: f.maxPrice?.toString() ?? '');
  }

  @override
  void dispose() {
    _customLocationController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  void _handleReset() {
    setState(() {
      _sort = 'latest';
      _selectedCategories.clear();
      _selectedLocations.clear();
      _selectedConditions.clear();
      _nearbyOnly = false;
      _customLocationController.clear();
      _minPriceController.clear();
      _maxPriceController.clear();
      _priceError = null;
    });
  }

  void _handleApply() {
    final minText = _minPriceController.text.trim();
    final maxText = _maxPriceController.text.trim();
    final minVal = minText.isEmpty ? null : int.tryParse(minText);
    final maxVal = maxText.isEmpty ? null : int.tryParse(maxText);

    if ((minText.isNotEmpty && minVal == null) ||
        (maxText.isNotEmpty && maxVal == null)) {
      setState(() {
        _priceError = 'Masukkan angka harga yang valid.';
      });
      return;
    }

    if (minVal != null && maxVal != null && minVal > maxVal) {
      setState(() {
        _priceError = 'Harga maksimum harus lebih besar atau sama dengan minimum.';
      });
      return;
    }

    final updated = widget.initialFilter.copyWith(
      sort: _sort,
      categories: _selectedCategories.toList(),
      locations: _selectedLocations.toList(),
      customLocation: _customLocationController.text.trim(),
      nearbyOnly: _nearbyOnly,
      conditions: _selectedConditions.toList(),
      minPrice: minVal,
      clearMinPrice: minVal == null,
      maxPrice: maxVal,
      clearMaxPrice: maxVal == null,
    );

    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Filter Barang',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _handleReset,
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            color: _dangerColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      _sectionTitle('Urutkan'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: SearchFilter.sortOptions.map((opt) {
                          final selected = _sort == opt.code;
                          return _SelectablePill(
                            label: opt.label,
                            selected: selected,
                            onTap: () => setState(() => _sort = opt.code),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('Kategori'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.categories.map((cat) {
                          final selected = _selectedCategories.contains(cat.code);
                          return _SelectablePill(
                            label: cat.label,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedCategories.remove(cat.code);
                                } else {
                                  _selectedCategories.add(cat.code);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('Lokasi Kota'),
                      const SizedBox(height: 8),
                      _buildNearbyTile(),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.locations.map((city) {
                          final selected = _selectedLocations.contains(city);
                          return _SelectablePill(
                            label: city,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedLocations.remove(city);
                                } else {
                                  _selectedLocations.add(city);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customLocationController,
                        textInputAction: TextInputAction.done,
                        decoration: _inputDecoration('Ketik nama kota lainnya...'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('Kondisi Barang'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.conditions.map((cond) {
                          final selected = _selectedConditions.contains(cond.code);
                          return _SelectablePill(
                            label: cond.label,
                            selected: selected,
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedConditions.remove(cond.code);
                                } else {
                                  _selectedConditions.add(cond.code);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('Rentang Harga (Rp / hari)'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _minPriceController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _inputDecoration('Min (cth. 10000)'),
                              style: const TextStyle(fontSize: 13),
                              onChanged: (_) {
                                if (_priceError != null) {
                                  setState(() => _priceError = null);
                                }
                              },
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '-',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _maxPriceController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _inputDecoration('Maks (cth. 50000)'),
                              style: const TextStyle(fontSize: 13),
                              onChanged: (_) {
                                if (_priceError != null) {
                                  setState(() => _priceError = null);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_priceError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _priceError!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _dangerColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _handleApply,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.primary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Terapkan Filter',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildNearbyTile() {
    final city = widget.userCity;
    final enabled = city != null && city.isNotEmpty;

    return InkWell(
      onTap: enabled ? () => setState(() => _nearbyOnly = !_nearbyOnly) : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _nearbyOnly ? AppColors.background : AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _nearbyOnly ? AppColors.primary : AppColors.border,
            width: _nearbyOnly ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _nearbyOnly ? Icons.check_box : Icons.check_box_outline_blank,
              size: 20,
              color: enabled
                  ? (_nearbyOnly ? AppColors.primary : AppColors.muted)
                  : AppColors.border,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                enabled
                    ? 'Kota Terdekat ($city)'
                    : 'Kota Terdekat (login & atur kota di profil)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: enabled ? FontWeight.w600 : FontWeight.w400,
                  color: enabled ? AppColors.text : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 12.5),
      filled: true,
      fillColor: AppColors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }
}

class _SelectablePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectablePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.white : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}
