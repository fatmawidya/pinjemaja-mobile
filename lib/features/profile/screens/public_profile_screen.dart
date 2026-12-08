import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/core/utils/layout.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_thread_screen.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_list_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/item/widgets/item_card.dart';
import 'package:pinjem_aja_mobile/features/profile/models/public_profile.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_service.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Dipanggil dari modul lain, contoh:
/// Navigator.push(context, MaterialPageRoute(
///   builder: (_) => PublicProfileScreen(userId: item.owner.id)));
class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key, required this.userId});

  final int userId;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  late final ProfileService _service;

  PublicProfile? _profile;
  bool _loading = true;
  String? _error; // gagal total (belum ada data)
  String? _refreshError; // gagal refresh, data lama tetap tampil
  int _req = 0; // hasil request lama dibuang
  int _itemsRefresh = 0; // naik tiap refresh, memicu muat ulang daftar barang

  @override
  void initState() {
    super.initState();
    _service = ProfileService(context.read<TokenStore>());
    _load();
  }

  @override
  void didUpdateWidget(covariant PublicProfileScreen old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) {
      _profile = null; // jangan tampilkan profil orang lain
      _load();
    }
  }

  Future<void> _load() async {
    final req = ++_req;
    setState(() {
      _loading = true;
      _error = null;
      _refreshError = null;
      _itemsRefresh++;
    });
    try {
      final p = await _service.getPublic(widget.userId);
      if (!mounted || req != _req) return;
      setState(() => _profile = p);
    } on ApiException catch (e) {
      if (!mounted || req != _req) return;
      final notFound = e.statusCode == 404;
      final msg = notFound
          ? 'Profil tidak ditemukan atau akun sudah tidak aktif.'
          : e.message;
      setState(() {
        if (_profile != null && !notFound) {
          _refreshError = msg; // data lama tetap tampil + banner
        } else {
          _profile = null;
          _error = msg;
        }
      });
    } finally {
      if (mounted && req == _req) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final viewerId = context.watch<AuthProvider?>()?.user?['id'];

    Widget body;
    if (profile == null && _loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (profile == null) {
      body = _ErrorState(message: _error ?? 'Gagal memuat profil.', onRetry: _load);
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: sidePadding(context),
            vertical: 16,
          ),
          children: [
            if (_refreshError != null) ...[
              _RefreshBanner(message: _refreshError!, onRetry: _load),
              const SizedBox(height: 12),
            ],
            _ProfileCard(profile: profile),
            if (viewerId != profile.userId) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () =>
                    ChatThreadScreen.openForUser(context, profile.userId),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Chat Pemilik'),
              ),
            ],
            const SizedBox(height: 20),
            _ItemsSection(
              key: ValueKey(profile.userId),
              userId: profile.userId,
              username: profile.username,
              refreshToken: _itemsRefresh,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Pemilik')),
      body: body,
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
    final initial =
        profile.username.isEmpty ? '?' : profile.username[0].toUpperCase();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primary,
              backgroundImage: profile.avatarUrl != null
                  ? NetworkImage(profile.avatarUrl!)
                  : null,
              child: profile.avatarUrl == null
                  ? Text(initial,
                      style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white))
                  : null,
            ),
            const SizedBox(height: 12),
            Text('@${profile.username}',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text)),
            const SizedBox(height: 6),
            Text(
              profile.bio.isEmpty ? 'Belum ada bio.' : profile.bio,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (profile.city.isNotEmpty)
                  _Chip(icon: Icons.location_on_outlined, label: profile.city),
                _Chip(
                  icon: Icons.star_rounded,
                  iconColor: AppColors.accent,
                  label: profile.hasRating
                      ? 'Rating ${profile.rating.toStringAsFixed(1)}'
                      : 'Belum ada rating',
                ),
                if (profile.joined != null)
                  _Chip(
                    icon: Icons.calendar_today_outlined,
                    label:
                        'Bergabung ${_months[profile.joined!.month - 1]} ${profile.joined!.year}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, this.iconColor});

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? AppColors.primary),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text)),
        ],
      ),
    );
  }
}

class _ItemsSection extends StatefulWidget {
  const _ItemsSection({
    super.key,
    required this.userId,
    required this.username,
    required this.refreshToken,
  });

  final int userId;
  final String username;
  final int refreshToken;

  @override
  State<_ItemsSection> createState() => _ItemsSectionState();
}

class _ItemsSectionState extends State<_ItemsSection> {
  static const _previewCount = 6;

  late final ItemService _service;
  List<ItemSummary> _items = const [];
  bool _loading = true;
  String? _error;
  int _req = 0; // hasil request lama dibuang

  @override
  void initState() {
    super.initState();

    final tokens = context.read<TokenStore>();
    _service = ItemService(
      null,
      tokenProvider: () async {
        await tokens.ensureLoaded();
        return tokens.authHeaders['Authorization'];
      },
    );

    _load();
  }

  @override
  void didUpdateWidget(covariant _ItemsSection old) {
    super.didUpdateWidget(old);
    if (old.refreshToken != widget.refreshToken) _load();
  }

  Future<void> _load() async {
    final req = ++_req;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.fetchItems(ownerId: widget.userId);
      if (!mounted || req != _req) return;
      setState(() => _items = items);
    } on ApiException catch (e) {
      if (!mounted || req != _req) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && req == _req) setState(() => _loading = false);
    }
  }

  void _openItem(ItemSummary item) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ItemDetailScreen(itemId: item.id, service: _service),
    ));
  }

  void _openAll() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ItemListScreen(
        title: 'Barang',
        icon: Icons.inventory_2_outlined,
        ownerId: widget.userId,
        ownerUsername: widget.username,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final initialLoad = _loading && _items.isEmpty;
    final failedEmpty = _error != null && _items.isEmpty;
    final showCount = !initialLoad && !failedEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                showCount
                    ? 'Barang yang Disewakan (${_items.length})'
                    : 'Barang yang Disewakan',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary),
              ),
            ),
            if (_items.length > _previewCount)
              TextButton(onPressed: _openAll, child: const Text('Lihat semua')),
          ],
        ),
        const SizedBox(height: 8),
        if (initialLoad)
          const SizedBox(
              height: 120, child: Center(child: CircularProgressIndicator()))
        else if (failedEmpty)
          _ItemsPlaceholder(
            icon: Icons.cloud_off_outlined,
            message: _error!,
            actionLabel: 'Coba lagi',
            onAction: _load,
          )
        else if (_items.isEmpty)
          const _ItemsPlaceholder(
            icon: Icons.inventory_2_outlined,
            message: 'Belum ada barang yang disewakan.',
          )
        else ...[
          if (_error != null) ...[
            _RefreshBanner(message: _error!, onRetry: _load),
            const SizedBox(height: 8),
          ],
          SizedBox(
            height: 285,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount:
                  _items.length > _previewCount ? _previewCount : _items.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: 168,
                child: ItemCard(
                  item: _items[index],
                  onTap: () => _openItem(_items[index]),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ItemsPlaceholder extends StatelessWidget {
  const _ItemsPlaceholder({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppColors.muted),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_off_outlined,
                size: 40, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.text)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _RefreshBanner extends StatelessWidget {
  const _RefreshBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 18, color: AppColors.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text('$message Data yang tampil mungkin belum terbaru.',
                style: const TextStyle(fontSize: 11, color: AppColors.text)),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
