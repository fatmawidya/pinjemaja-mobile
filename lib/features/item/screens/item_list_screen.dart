import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/my_items_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:provider/provider.dart';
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
  });

  final IconData icon;
  final String title;
  final ItemService? service;
  final int? ownerId;
  final String? ownerUsername;

  @override
  State<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends State<ItemListScreen> {
  late final ItemService _service;

  List<ItemSummary> _items = const [];
  String? _selectedCategory;
  bool _loading = true;
  String? _error;

  bool get _isOwnerFiltered => widget.ownerId != null;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ItemService(_tryReadCookieRequest());
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  CookieRequest? _tryReadCookieRequest() {
    try {
      return Provider.of<CookieRequest>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  bool _isLoggedIn() {
    try {
      return Provider.of<AuthProvider>(context, listen: false).isLoggedIn;
    } catch (_) {
      return false;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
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
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _openAddItem() async {
    if (!_isLoggedIn() && widget.service == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
      if (!mounted) return;
      if (!_isLoggedIn()) return;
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
        : 'Katalog Barang';

    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitle),
        actions: _isOwnerFiltered
            ? null
            : [
                TextButton.icon(
                  onPressed: _openMyItems,
                  icon: const Icon(
                    Icons.storefront_outlined,
                    color: AppColors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'Etalase Saya',
                    style: TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
      ),
      floatingActionButton: _isOwnerFiltered
          ? null
          : FloatingActionButton.extended(
              onPressed: _openAddItem,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Barang'),
            ),
      body: Column(
        children: [
          _buildCategoryChips(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Container(
      color: AppColors.white,
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Semua'),
              selected: _selectedCategory == null,
              selectedColor: AppColors.accent.withValues(alpha: 0.3),
              onSelected: (_) {
                if (_selectedCategory != null) {
                  setState(() => _selectedCategory = null);
                  _load();
                }
              },
            ),
          ),
          ...itemCategories.map((cat) {
            final selected = _selectedCategory == cat.code;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(cat.label),
                selected: selected,
                selectedColor: AppColors.accent.withValues(alpha: 0.3),
                onSelected: (_) {
                  setState(() {
                    _selectedCategory = selected ? null : cat.code;
                  });
                  _load();
                },
              ),
            );
          }),
        ],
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
              const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: _items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.62,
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
