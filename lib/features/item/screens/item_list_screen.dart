import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/my_items_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_auth_helper.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_form_screen.dart';

class ItemListScreen extends StatefulWidget {
  const ItemListScreen({
    super.key,
    required this.title,
    required this.icon,
    this.service,
    this.ownerId,
    this.ownerUsername,
    this.initialCategory,
  });

  final IconData icon;
  final String title;
  final ItemService? service;
  final int? ownerId;
  final String? ownerUsername;
  final String? initialCategory;

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  late final ItemService _service;

  List<ItemSummary> _items = const [];
  String? _selectedCategory;
  bool _loading = true;
  bool _needsLogin = false;
  String? _error;

  bool get _isOwnerFiltered => widget.ownerId != null;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _service = resolveItemService(context, widget.service);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ensureItemAuthChecked(context);
      _load();
    });
  }

  bool _isLoggedIn() =>
      tryReadItemDependency<AuthProvider>(context)?.isLoggedIn ?? false;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    try {
      final items = await _service.fetchItems(
        ownerId: widget.ownerId,
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on ItemApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await clearItemAuthSession(context);
        if (!mounted) return;
      }
      setState(() {
        _needsLogin = e.statusCode == 401;
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _openAddItem() async {
    if (!_isLoggedIn() && widget.service == null) {
      final loggedIn = await openItemAuthScreen(context);
      if (!mounted) return;
      if (!loggedIn && !_isLoggedIn()) return;
    }
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(builder: (_) => ItemFormScreen(service: _service)),
    );
    if (result != null && mounted) {
      await _load();
    }
  }

  void _openMyItems() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MyItemsScreen(service: _service)),
    ).then((_) {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appBarTitle = _isOwnerFiltered
        ? (widget.ownerUsername != null
            ? 'Barang @${widget.ownerUsername}'
            : widget.title)
        : 'Rekomendasi Barang';

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        actions: _isOwnerFiltered
            ? null
            : [
                IconButton(
                  tooltip: 'Etalase Barang Saya',
                  onPressed: _openMyItems,
                  icon: const Icon(
                    Icons.storefront_outlined,
                    color: AppColors.white,
                  ),
                ),
              ],
      ),
      body: Column(
        children: [
          if (!_isOwnerFiltered) _buildHeaderRow(),
          _buildCategoryChips(),
          const SizedBox(height: 4),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Semua Barang',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          ElevatedButton.icon(
            onPressed: _openAddItem,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Tambah Barang',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          _buildChip(
            label: 'Semua',
            selected: _selectedCategory == null,
            onTap: () {
              if (_selectedCategory != null) {
                setState(() => _selectedCategory = null);
                _load();
              }
            },
          ),
          ...itemCategories.map((cat) {
            final selected = _selectedCategory == cat.code;
            return _buildChip(
              label: cat.label,
              selected: selected,
              onTap: () {
                setState(() {
                  _selectedCategory = selected ? null : cat.code;
                });
                _load();
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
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
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _needsLogin ? Icons.lock_outline : Icons.error_outline,
                size: 48,
                color: _needsLogin ? AppColors.secondary : AppColors.danger,
              ),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (_needsLogin)
                ElevatedButton(
                  onPressed: () async {
                    final loggedIn = await openItemAuthScreen(context);
                    if (loggedIn && mounted) _load();
                  },
                  child: const Text('Masuk / Daftar'),
                )
              else
                ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            const SizedBox(height: 100),
            Icon(widget.icon, size: 56, color: AppColors.secondary),
            const SizedBox(height: 12),
            Text(
              _selectedCategory == null
                  ? 'Belum ada barang yang tersedia.'
                  : 'Belum ada barang di kategori ini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            if (_selectedCategory != null) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () {
                    setState(() => _selectedCategory = null);
                    _load();
                  },
                  child: const Text('Lihat semua barang'),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            itemCount: _items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.67,
            ),
            itemBuilder: (context, index) {
              final item = _items[index];
              return ItemCard(
                item: item,
                onTap: () async {
                  final changed = await Navigator.of(context).push<dynamic>(
                    MaterialPageRoute(
                      builder: (_) => ItemDetailScreen(
                        itemId: item.id,
                        service: _service,
                      ),
                    ),
                  );
                  if (changed == true && mounted) _load();
                },
              );
            },
          );
        },
      ),
    );
  }
}
