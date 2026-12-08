import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_list_screen.dart';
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
      toolbarHeight: 62,
      titleSpacing: 16,
      title: Row(
        children: [
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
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
              borderRadius: BorderRadius.circular(24),
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 18, color: AppColors.muted),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cari barang di sini...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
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
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PLATFORM BERBAGI BARANG BERBASIS KOMUNITAS',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
              children: [
                TextSpan(
                  text: 'Butuh barang sesekali?\n',
                  style: TextStyle(color: AppColors.white),
                ),
                TextSpan(
                  text: 'PinjemAja',
                  style: TextStyle(color: AppColors.accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Pinjam perlengkapan yang kamu butuhkan,\nsewakan barang yang jarang kamu pakai.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFFE6ECE8),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightPills() {
    const labels = ['Hemat Biaya', 'Bebas Limbah', 'Transaksi Aman'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: Text(
                labels[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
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
    // Tampilkan 12 kategori utama dalam grid 4x3 sesuai desain
    final visibleCategories = itemCategories.take(12).toList();
    return Column(
      children: [
        const Text(
          'KATEGORI',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14.5,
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
                childAspectRatio: 0.96,
              ),
              itemBuilder: (context, index) {
                final cat = visibleCategories[index];
                final emoji = _categoryEmoji(cat.code);
                final label = cat.code == 'olahraga' ? 'Olahraga' : cat.label;
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => _openCatalog(initialCategory: cat.code),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              emoji,
                              style: const TextStyle(fontSize: 26, height: 1.1),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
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
                fontFamily: 'Poppins',
                fontSize: 14.5,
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
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4F7957),
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: Color(0xFF4F7957),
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
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                    ),
                    children: [
                      TextSpan(
                        text: 'Tentang ',
                        style: TextStyle(color: AppColors.primary),
                      ),
                      TextSpan(
                        text: 'Pinjem',
                        style: TextStyle(color: AppColors.white),
                      ),
                      TextSpan(
                        text: 'Aja',
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Image.asset(
                'assets/images/logo.png',
                width: 72,
                height: 72,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.inventory_2_outlined,
                  size: 48,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Barang yang jarang dipakai\nbisa jadi sangat berguna untuk orang lain.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'PinjemAja adalah platform sewa-menyewa peer-to-peer yang menghubungkanmu dengan komunitas sekitar.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: AppColors.primary,
              height: 1.45,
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
              fontFamily: 'Poppins',
              fontSize: 14,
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
                  subtitle: 'Ajukan Sewa & transaksi',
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

  String _categoryEmoji(String code) {
    switch (code) {
      case 'camping':
        return '⛺';
      case 'perkakas':
        return '🔨';
      case 'fotografi':
        return '📷';
      case 'fashion':
        return '👔';
      case 'buku':
        return '📚';
      case 'olahraga':
        return '⚽';
      case 'game':
        return '🎮';
      case 'travel':
        return '🧳';
      case 'elektronik':
        return '📺';
      case 'hobi':
        return '🎸';
      case 'otomotif':
        return '🚗';
      case 'aksesoris':
        return '⌚';
      default:
        return '🧹';
    }
  }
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
