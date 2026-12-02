import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:provider/provider.dart';

import '../models/search_filter.dart';
import '../models/search_history.dart';
import '../models/search_item.dart';
import '../services/search_service.dart';
import '../widgets/search_empty_state.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/search_item_card.dart';

const Color _dangerColor = Color(0xFFC81414);

class SearchScreen extends StatefulWidget {
  final IconData icon;
  final String title;
  final SearchService? service;
  final ValueChanged<SearchItem>? onItemTap;

  const SearchScreen({
    super.key,
    required this.title,
    required this.icon,
    this.service,
    this.onItemTap,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final SearchService _service;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  SearchFilter _filter = const SearchFilter();
  List<SearchItem> _items = const [];
  List<SearchHistoryItem> _history = const [];
  List<String> _availableLocations = SearchFilter.defaultLocations;
  List<FilterOption> _availableCategories = SearchFilter.defaultCategories;
  List<FilterOption> _availableConditions = SearchFilter.defaultConditions;
  String? _userCity;

  bool _isLoading = true;
  String? _errorMessage;
  int _requestSequence = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? SearchService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  CookieRequest? _tryReadCookieRequest() {
    try {
      return Provider.of<CookieRequest>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _fetchFilterOptions(),
      _performSearch(),
    ]);
  }

  List<FilterOption> _orderCategories(List<FilterOption> incoming) {
    const priority = ['game', 'elektronik', 'camping', 'fotografi'];
    final list = List<FilterOption>.from(incoming);
    list.sort((a, b) {
      final ia = priority.indexOf(a.code);
      final ib = priority.indexOf(b.code);
      if (ia != -1 && ib != -1) return ia.compareTo(ib);
      if (ia != -1) return -1;
      if (ib != -1) return 1;
      return 0;
    });
    return list;
  }

  Future<void> _fetchFilterOptions() async {
    try {
      final options = await _service.fetchFilterOptions(
        request: _tryReadCookieRequest(),
      );
      if (!mounted) return;
      setState(() {
        _availableLocations = options.locations;
        _availableCategories = _orderCategories(options.categories);
        _availableConditions = options.conditions;
        if (options.userCity != null) {
          _userCity = options.userCity;
        }
      });
    } catch (_) {
      // Tetap gunakan daftar pilihan bawaan jika endpoint opsi gagal dimuat.
    }
  }

  Future<void> _performSearch({bool showLoader = true}) async {
    final currentSeq = ++_requestSequence;
    if (showLoader && mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _service.searchItems(
        _filter,
        request: _tryReadCookieRequest(),
      );
      if (!mounted || currentSeq != _requestSequence) return;
      setState(() {
        _items = result.items;
        _history = result.history;
        if (result.userCity != null) {
          _userCity = result.userCity;
        }
        _isLoading = false;
        _errorMessage = null;
      });
    } on SearchException catch (e) {
      if (!mounted || currentSeq != _requestSequence) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted || currentSeq != _requestSequence) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Gagal terhubung ke server. Periksa koneksi atau jalankan backend Django.';
      });
    }
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final trimmed = value.trim();
      if (trimmed == _filter.query) return;
      setState(() {
        _filter = _filter.copyWith(query: trimmed);
      });
      _performSearch();
    });
  }

  void _onQuerySubmitted(String value) {
    _debounce?.cancel();
    setState(() {
      _filter = _filter.copyWith(query: value.trim());
    });
    _performSearch();
  }

  void _onQuickCategoryTap(String? categoryCode) {
    setState(() {
      if (categoryCode == null) {
        _filter = _filter.copyWith(categories: const []);
      } else {
        final next = List<String>.from(_filter.categories);
        if (next.contains(categoryCode)) {
          next.remove(categoryCode);
        } else {
          next.add(categoryCode);
        }
        _filter = _filter.copyWith(categories: next);
      }
    });
    _performSearch();
  }

  Future<void> _openFilterSheet() async {
    final updated = await SearchFilterSheet.show(
      context,
      initialFilter: _filter,
      categories: _availableCategories,
      conditions: _availableConditions,
      locations: _availableLocations,
      userCity: _userCity,
    );
    if (updated == null || !mounted) return;
    setState(() {
      _filter = updated;
    });
    await _performSearch();
  }

  void _resetAllFilters() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _filter = _filter.resetAll();
    });
    _performSearch();
  }

  void _applyHistoryKeyword(String keyword) {
    _debounce?.cancel();
    _searchController.text = keyword;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: keyword.length),
    );
    setState(() {
      _filter = _filter.copyWith(query: keyword);
    });
    _performSearch();
  }

  Future<void> _deleteSingleHistory(SearchHistoryItem item) async {
    try {
      final updated = await _service.deleteHistory(
        item.id,
        request: _tryReadCookieRequest(),
      );
      if (!mounted) return;
      setState(() {
        _history = updated;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus riwayat pencarian.')),
      );
    }
  }

  Future<void> _clearAllHistory() async {
    try {
      await _service.clearHistory(request: _tryReadCookieRequest());
      if (!mounted) return;
      setState(() {
        _history = const [];
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membersihkan riwayat pencarian.')),
      );
    }
  }

  void _handleItemTap(SearchItem item) {
    if (widget.onItemTap != null) {
      widget.onItemTap!(item);
      return;
    }
    _showItemPreviewSheet(item);
  }

  void _showItemPreviewSheet(SearchItem item) {
    showModalBottomSheet<void>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 520),
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        item.statusDisplay,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.categoryDisplay,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.formattedPrice} / hari',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _dangerColor,
                  ),
                ),
                const SizedBox(height: 12),
                _metaRow('Kondisi', item.conditionDisplay),
                _metaRow('Lokasi', item.location),
                if (item.ownerUsername.isNotEmpty)
                  _metaRow('Pemilik', '@${item.ownerUsername}'),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    item.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appBarTitle =
        widget.title == 'Search' ? 'Cari Barang' : widget.title;

    return Scaffold(
      appBar: AppBar(title: Text(appBarTitle)),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => _performSearch(showLoader: false),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchAndFilterRow(),
                    const SizedBox(height: 12),
                    _buildQuickCategoryChips(),
                    if (_hasExtraActiveChips) ...[
                      const SizedBox(height: 10),
                      _buildActiveFilterTags(),
                    ],
                    if (_history.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildHistorySection(),
                    ],
                    const SizedBox(height: 14),
                    _buildResultCountHeader(),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            ..._buildContentSlivers(),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterRow() {
    final activeCount = _filter.activeFilterCount;

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: _onQueryChanged,
            onSubmitted: _onQuerySubmitted,
            style: const TextStyle(fontSize: 13.5, color: AppColors.text),
            decoration: InputDecoration(
              hintText: 'Cari barang di PinjemAja...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.muted,
              ),
              prefixIcon: const Icon(
                Icons.search,
                color: AppColors.muted,
                size: 20,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus kata kunci',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        _onQuerySubmitted('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: _openFilterSheet,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Filter',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  if (activeCount > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$activeCount',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickCategoryChips() {
    final allSelected = _filter.categories.isEmpty;

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _availableCategories.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _categoryChip(
              label: 'Semua',
              selected: allSelected,
              onTap: () => _onQuickCategoryTap(null),
            );
          }
          final cat = _availableCategories[index - 1];
          final selected = _filter.categories.contains(cat.code);
          return _categoryChip(
            label: cat.label,
            selected: selected,
            onTap: () => _onQuickCategoryTap(cat.code),
          );
        },
      ),
    );
  }

  Widget _categoryChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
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
          alignment: Alignment.center,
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

  bool get _hasExtraActiveChips {
    return _filter.nearbyOnly ||
        _filter.locations.isNotEmpty ||
        _filter.customLocation.trim().isNotEmpty ||
        _filter.conditions.isNotEmpty ||
        _filter.minPrice != null ||
        _filter.maxPrice != null ||
        _filter.sort != 'latest';
  }

  Widget _buildActiveFilterTags() {
    final tags = <Widget>[];

    if (_filter.nearbyOnly) {
      final label =
          _userCity != null ? 'Kota Terdekat ($_userCity)' : 'Kota Terdekat';
      tags.add(_removableFilterTag(label, () {
        setState(() => _filter = _filter.copyWith(nearbyOnly: false));
        _performSearch();
      }));
    }

    for (final loc in _filter.locations) {
      tags.add(_removableFilterTag(loc, () {
        final next = List<String>.from(_filter.locations)..remove(loc);
        setState(() => _filter = _filter.copyWith(locations: next));
        _performSearch();
      }));
    }

    if (_filter.customLocation.trim().isNotEmpty) {
      tags.add(_removableFilterTag(_filter.customLocation.trim(), () {
        setState(() => _filter = _filter.copyWith(customLocation: ''));
        _performSearch();
      }));
    }

    for (final cond in _filter.conditions) {
      final label = _availableConditions
          .firstWhere(
            (c) => c.code == cond,
            orElse: () => FilterOption(code: cond, label: cond),
          )
          .label;
      tags.add(_removableFilterTag('Kondisi: $label', () {
        final next = List<String>.from(_filter.conditions)..remove(cond);
        setState(() => _filter = _filter.copyWith(conditions: next));
        _performSearch();
      }));
    }

    if (_filter.minPrice != null || _filter.maxPrice != null) {
      final minLabel = _filter.minPrice != null ? 'Rp${_filter.minPrice}' : '0';
      final maxLabel =
          _filter.maxPrice != null ? 'Rp${_filter.maxPrice}' : 'Maks';
      tags.add(_removableFilterTag('$minLabel - $maxLabel', () {
        setState(() {
          _filter = _filter.copyWith(clearMinPrice: true, clearMaxPrice: true);
        });
        _performSearch();
      }));
    }

    if (_filter.sort != 'latest') {
      final label = SearchFilter.sortOptions
          .firstWhere(
            (s) => s.code == _filter.sort,
            orElse: () => FilterOption(code: _filter.sort, label: _filter.sort),
          )
          .label;
      tags.add(_removableFilterTag('Urut: $label', () {
        setState(() => _filter = _filter.copyWith(sort: 'latest'));
        _performSearch();
      }));
    }

    return Wrap(spacing: 6, runSpacing: 6, children: tags);
  }

  Widget _removableFilterTag(String label, VoidCallback onRemove) {
    return Container(
      padding: const EdgeInsets.only(left: 10, right: 6, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.white,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pencarian Terakhir',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ),
            GestureDetector(
              onTap: _clearAllHistory,
              child: const Text(
                'Hapus Semua',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _dangerColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _history.map((entry) {
            return Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => _applyHistoryKeyword(entry.keyword),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 10,
                        right: 6,
                        top: 5,
                        bottom: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            size: 13,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            entry.keyword,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => _deleteSingleHistory(entry),
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(14),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                      child: Icon(
                        Icons.close_rounded,
                        size: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildResultCountHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${_items.length}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Barang Ditemukan',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildContentSlivers() {
    if (_isLoading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      ];
    }

    if (_errorMessage != null) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 36,
                        color: _dangerColor,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: _performSearch,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }

    if (_items.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SearchEmptyState(
                  query: _filter.query,
                  hasActiveFilters: _filter.hasAnyFilter,
                  onResetAll: _resetAllFilters,
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisExtent: 274,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = _items[index];
              return SearchItemCard(
                item: item,
                onTap: () => _handleItemTap(item),
              );
            },
            childCount: _items.length,
          ),
        ),
      ),
    ];
  }
}
