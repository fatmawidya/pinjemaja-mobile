import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_thread_screen.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_form_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_list_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_auth_helper.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_dialogs.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/public_profile_screen.dart';
import 'package:pinjem_aja_mobile/features/transaction/screens/transaction_form_screen.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:pinjem_aja_mobile/features/transaction/screens/transaction_form_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({
    super.key,
    required this.itemId,
    this.service,
  });

  final String itemId;
  final ItemService? service;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late final ItemService _service;
  final PageController _pageController = PageController();

  ItemDetail? _item;
  bool _loading = true;
  bool _needsLogin = false;
  String? _error;
  int _currentPage = 0;
  bool _mutated = false;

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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isLoggedIn() =>
      tryReadItemDependency<AuthProvider>(context, listen: true)?.isLoggedIn ??
      false;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    try {
      final detail = await _service.fetchItemDetail(widget.itemId);
      if (!mounted) return;
      setState(() {
        _item = detail;
        _loading = false;
        if (_currentPage >= detail.images.length) _currentPage = 0;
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

  Future<void> _openEdit(ItemDetail item) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(item: item, service: _service),
      ),
    );
    if (!mounted) return;
    if (result is ItemDetail) {
      setState(() {
        _item = result;
        _mutated = true;
      });
    } else if (result == true) {
      _mutated = true;
      await _load();
    }
  }

  Future<void> _deleteItem(ItemDetail item) async {
    var unauthorized = false;
    final deleted = await confirmAndDeleteItem(
      context: context,
      service: _service,
      itemId: item.id,
      itemName: item.name,
      onUnauthorized: () => unauthorized = true,
    );
    if (!mounted) return;
    if (unauthorized) {
      final loggedIn = await openItemAuthScreen(context);
      if (loggedIn && mounted) await _load();
      return;
    }
    if (deleted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _isLoggedIn();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_mutated ? true : null);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: _buildBody(),
        bottomNavigationBar: _item == null
            ? null
            : _buildBottomBar(_item!, loggedIn),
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
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.text),
              ),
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
                ElevatedButton(
                  onPressed: _load,
                  child: const Text('Coba Lagi'),
                ),
            ],
          ),
        ),
      );
    }

    final item = _item!;
    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCarousel(item),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemStatusBadge(
                    displayStatus: item.displayStatus,
                    label: item.statusLabel,
                    fullWidth: false,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.formattedPrice} / hari',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.danger,
                    ),
                  ),
                  const Divider(height: 24, color: AppColors.border),
                  const Text(
                    'Detail Produk',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildSpecsSection(item),
                  const SizedBox(height: 12),
                  Text(
                    item.description,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildOwnerCard(item),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarousel(ItemDetail item) {
    final images = item.images;
    if (images.isEmpty) {
      return Container(
        height: 220,
        width: double.infinity,
        color: AppColors.primary,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, size: 48, color: AppColors.accent),
            SizedBox(height: 8),
            Text(
              'Belum ada foto',
              style: TextStyle(color: AppColors.white, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, index) {
              return Image.network(
                images[index].url,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.primary,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: AppColors.accent,
                  ),
                ),
              );
            },
          ),
          if (images.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(images.length, (i) {
                  final active = i == _currentPage;
                  return Container(
                    width: active ? 8 : 6,
                    height: active ? 8 : 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.accent
                          : AppColors.white.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
          Positioned(
            right: 12,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentPage + 1}/${images.length}',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecsSection(ItemDetail item) {
    return Column(
      children: [
        _specRow('Kategori', item.categoryDisplay),
        const SizedBox(height: 6),
        _specRow('Kondisi', item.conditionDisplay),
        const SizedBox(height: 6),
        _specRow('Lokasi', item.city),
      ],
    );
  }

  Widget _specRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.text,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOwnerCard(ItemDetail item) {
    final owner = item.owner;
    final initial =
        owner.username.isNotEmpty ? owner.username[0].toUpperCase() : '?';

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (widget.service == null ||
              tryReadItemDependency<TokenStore>(context) != null) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PublicProfileScreen(userId: owner.id),
              ),
            );
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ItemListScreen(
                title: 'Barang @${owner.username}',
                icon: Icons.inventory_2_outlined,
                ownerId: owner.id,
                ownerUsername: owner.username,
                service: _service,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary,
                backgroundImage: owner.avatarUrl != null
                    ? NetworkImage(owner.avatarUrl!)
                    : null,
                child: owner.avatarUrl == null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.isOwner
                          ? '${owner.username} (Pemilik)'
                          : owner.username,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.isOwner
                          ? 'Barang milik Anda • Lihat Profil'
                          : '${owner.city} • Lihat Profil',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(ItemDetail item, bool loggedIn) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: item.isOwner
            ? Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _openEdit(item),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Edit Barang',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _deleteItem(item),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Hapus Barang',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              )
            : loggedIn
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => ChatThreadScreen.openForItem(context, item.id),
                          icon: const Icon(
                            Icons.chat_bubble_outline,
                            size: 18,
                          ),
                          label: const Text('Chat Pemilik'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: item.isAvailable
                              ? () async {
                                  final created = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TransactionFormScreen(
                                        itemId: item.id,
                                        itemNama: item.name,
                                        itemHarga: item.price.toString(), // Pastikan tipe data sesuai
                                        itemImageUrl: item.images.isNotEmpty ? item.images.first.url : null,
                                      ),
                                    ),
                                  );

                                  // Jika berhasil dibuat, refresh halaman detail
                                  if (created == true && mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Permintaan peminjaman berhasil diajukan.'),
                                      ),
                                    );
                                    _load();
                                  }
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.primary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            item.isAvailable
                                ? 'Ajukan Pinjaman'
                                : 'Tidak Tersedia',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  )
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final loggedIn = await openItemAuthScreen(context);
                        if (loggedIn && mounted) _load();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Masuk untuk Meminjam',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
      ),
    );
  }
}
