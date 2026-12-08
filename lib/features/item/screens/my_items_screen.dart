import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_auth_helper.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_dialogs.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:pinjem_aja_mobile/menu.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_form_screen.dart';

class MyItemsScreen extends StatefulWidget {
  const MyItemsScreen({super.key, this.service});

  final ItemService? service;

  @override
  State<MyItemsScreen> createState() => _MyItemsScreenState();
}

class _MyItemsScreenState extends State<MyItemsScreen> {
  late final ItemService _service;

  List<ItemSummary> _items = const [];
  bool _loading = true;
  bool _needsLogin = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = resolveItemService(context, widget.service);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ensureItemAuthChecked(context);
      _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    try {
      final items = await _service.fetchMyItems();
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
        _loading = false;
        _needsLogin = e.statusCode == 401;
        _error = e.message;
      });
    }
  }

  Future<void> _openCreate() async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(builder: (_) => ItemFormScreen(service: _service)),
    );
    if (result != null && mounted) {
      await _load();
    }
  }

  Future<void> _openEdit(ItemSummary summary) async {
    try {
      final detail = await _service.fetchItemDetail(summary.id);
      if (!mounted) return;
      final result = await Navigator.of(context).push<dynamic>(
        MaterialPageRoute(
          builder: (_) => ItemFormScreen(item: detail, service: _service),
        ),
      );
      if (result != null && mounted) {
        await _load();
      }
    } on ItemApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await handleItemUnauthorized(context, message: e.message, openLogin: false);
        if (!mounted) return;
        setState(() {
          _needsLogin = true;
          _error = e.message;
        });
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
        );
    }
  }

  Future<void> _deleteItem(ItemSummary item) async {
    final deleted = await confirmAndDeleteItem(
      context: context,
      service: _service,
      itemId: item.id,
      itemName: item.name,
      onUnauthorized: () {
        if (!mounted) return;
        setState(() {
          _needsLogin = true;
          _error = 'Sesi berakhir. Silakan masuk lagi.';
        });
      },
    );
    if (deleted && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Etalase Barang')),
      body: _buildBody(),
      bottomNavigationBar: const AppBottomNavBar(selectedIndex: 4),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_needsLogin) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 52, color: AppColors.secondary),
              const SizedBox(height: 12),
              const Text(
                'Masuk dulu untuk mengelola etalase barangmu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: AppColors.text),
              ),
              if (_error != null && _error!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final loggedIn = await openItemAuthScreen(context);
                  if (loggedIn && mounted) _load();
                },
                child: const Text('Masuk / Daftar'),
              ),
            ],
          ),
        ),
      );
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
            const SizedBox(height: 120),
            const Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: AppColors.secondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Kamu belum punya barang.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ketuk tombol Tambah Barang untuk mulai menyewakan barangmu.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton.icon(
                onPressed: _openCreate,
                icon: const Icon(Icons.add),
                label: const Text('Tambah Barang Pertama'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Barang Milik Saya (${_items.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _openCreate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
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
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: _items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.54,
                  ),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    return ItemCard(
                      item: item,
                      showActions: true,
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
                      onEdit: () => _openEdit(item),
                      onDelete: () => _deleteItem(item),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
