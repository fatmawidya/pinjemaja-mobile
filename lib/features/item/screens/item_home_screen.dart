import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_list_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/my_items_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_auth_helper.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/search/screens/search_screen.dart';
import 'package:pinjem_aja_mobile/main.dart';

class ItemHomeScreen extends StatefulWidget {
  const ItemHomeScreen({
    super.key,
    this.service,
    this.onSearchTap,
  });

  final ItemService? service;
  final VoidCallback? onSearchTap;

  @override
  State<ItemHomeScreen> createState() => _ItemHomeScreenState();
}

class _ItemHomeScreenState extends State<ItemHomeScreen> {
  static const int _recommendedLimit = 4;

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
      final items = await _service.fetchItems();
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

  void _openCatalog({String? initialCategory}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ItemListScreen(
          title: 'Rekomendasi Barang',
          icon: Icons.inventory_2_outlined,
          service: _service,
          initialCategory: initialCategory,
        ),
      ),
    ).then((_) {
      if (mounted) _load();
    });
  }

  void _openMyItems() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MyItemsScreen(service: _service)),
    ).then((_) {
      if (mounted) _load();
    });
  }

  void _openSearch() {
    if (widget.onSearchTap != null) {
      widget.onSearchTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SearchScreen(
          title: 'Search',
          icon: Icons.search,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildHeroBanner(),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildHighlightPills(),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildCategorySection(),
              ),
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildRecommendationsSection(),
              ),
              const SizedBox(height: 22),
              _buildAboutBanner(),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildHowToBorrowCard(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              children: [
                TextSpan(
                  text: 'Pinjem',
                  style: TextStyle(color: AppColors.white),
                ),
                TextSpan(
                  text: 'Aja',
                  style: TextStyle(color: AppColors.accent),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: _openSearch,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 18, color: AppColors.muted),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Cari barang di sini...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Etalase Barang Saya',
            onPressed: _openMyItems,
            icon: const Icon(
              Icons.storefront_outlined,
              color: AppColors.white,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PLATFORM RENTAL BARANG BERBASIS KOMUNITAS',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
              children: [
                TextSpan(
                  text: 'Butuh barang sesekali?\n',
                  style: TextStyle(color: AppColors.white),
                ),
                TextSpan(
                  text: 'Pinjem',
                  style: TextStyle(color: AppColors.white),
                ),
                TextSpan(
                  text: 'Aja',
                  style: TextStyle(color: AppColors.accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pinjam perlengkapan yang kamu butuhkan, atau sewakan barang yang jarang kamu pakai.',
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFFDCE6E0),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightPills() {
    const labels = ['Hemat Biaya', 'Bebas Ribet', 'Transaksi Aman'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                labels[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCategorySection() {
    // Tampilkan 12 kategori utama dalam grid 4x3 agar rapi seperti desain
    final visibleCategories = itemCategories.take(12).toList();
    return Column(
      children: [
        const Text(
          'KATEGORI',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 600 ? 6 : 4;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleCategories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (context, index) {
                final cat = visibleCategories[index];
                final meta = _categoryVisual(cat.code);
                return Material(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: () => _openCatalog(initialCategory: cat.code),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: meta.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(meta.icon, size: 20, color: meta.color),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            cat.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecommendationsSection() {
    final previewItems = _items.take(_recommendedLimit).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'REKOMENDASI BARANG',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 0.4,
              ),
            ),
            InkWell(
              onTap: () => _openCatalog(),
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.text),
                ),
                const SizedBox(height: 10),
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
          )
        else if (previewItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Belum ada barang yang tersedia.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: previewItems.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.67,
                ),
                itemBuilder: (context, index) {
                  final item = previewItems[index];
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
      ],
    );
  }

  Widget _buildAboutBanner() {
    return Container(
      color: AppColors.accent,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    children: [
                      TextSpan(
                        text: 'Tentang ',
                        style: TextStyle(color: AppColors.primary),
                      ),
                      TextSpan(
                        text: 'PinjemAja',
                        style: TextStyle(color: AppColors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Barang yang jarang dipakai bisa jadi sangat berguna untuk orang lain.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'PinjemAja adalah platform sewa-menyewa peer-to-peer yang menghubungkanmu dengan komunitas sekitar.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 32,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowToBorrowCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cara Pinjam di PinjemAja',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StepTile(
                  number: '1',
                  title: 'Temukan',
                  subtitle: 'Cari barang terdekat',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _StepTile(
                  number: '2',
                  title: 'Pinjam',
                  subtitle: 'Ajukan sewa & transaksi',
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          _StepTile(
            number: '3',
            title: 'Kembalikan',
            subtitle: 'Gunakan & kembalikan',
          ),
        ],
      ),
    );
  }

  _CategoryVisual _categoryVisual(String code) {
    switch (code) {
      case 'camping':
        return const _CategoryVisual(Icons.terrain_rounded, Color(0xFF2E7D32));
      case 'perkakas':
        return const _CategoryVisual(Icons.build_rounded, Color(0xFF5D4037));
      case 'fotografi':
        return const _CategoryVisual(Icons.photo_camera_rounded, Color(0xFF1565C0));
      case 'fashion':
        return const _CategoryVisual(Icons.checkroom_rounded, Color(0xFFC2185B));
      case 'buku':
        return const _CategoryVisual(Icons.menu_book_rounded, Color(0xFF6A1B9A));
      case 'olahraga':
        return const _CategoryVisual(Icons.sports_basketball_rounded, Color(0xFFEF6C00));
      case 'game':
        return const _CategoryVisual(Icons.sports_esports_rounded, Color(0xFF283593));
      case 'travel':
        return const _CategoryVisual(Icons.luggage_rounded, Color(0xFF00838F));
      case 'elektronik':
        return const _CategoryVisual(Icons.devices_rounded, Color(0xFF37474F));
      case 'hobi':
        return const _CategoryVisual(Icons.palette_rounded, Color(0xFFD84315));
      case 'otomotif':
        return const _CategoryVisual(Icons.two_wheeler_rounded, Color(0xFF455A64));
      case 'aksesoris':
        return const _CategoryVisual(Icons.watch_rounded, Color(0xFFAD1457));
      default:
        return const _CategoryVisual(Icons.inventory_2_rounded, AppColors.primary);
    }
  }
}

class _CategoryVisual {
  const _CategoryVisual(this.icon, this.color);

  final IconData icon;
  final Color color;
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
