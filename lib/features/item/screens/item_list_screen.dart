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
    };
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
}
