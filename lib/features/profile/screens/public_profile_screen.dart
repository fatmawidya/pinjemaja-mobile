import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/profile/models/public_profile.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_service.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Dipanggil dari modul lain, contoh:
/// Navigator.push(context, MaterialPageRoute(
///   builder: (_) => PublicProfileScreen(userId: item.ownerId)));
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

  @override
  void initState() {
    super.initState();
    _service = ProfileService(context.read<CookieRequest>());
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
          padding: const EdgeInsets.all(16),
          children: [
            if (_refreshError != null) ...[
              _RefreshBanner(message: _refreshError!, onRetry: _load),
              const SizedBox(height: 12),
            ],
            _ProfileCard(profile: profile),
            const SizedBox(height: 20),
            const _ItemsSection(), // TODO: sambungkan ke endpoint Item (Della)
            // TODO: tombol "Chat Pemilik" setelah alur chat disepakati (Fatma)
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

/// Placeholder sampai endpoint daftar barang per pemilik tersedia.
class _ItemsSection extends StatelessWidget {
  const _ItemsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Barang yang Disewakan',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primary)),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Column(
            children: [
              Icon(Icons.inventory_2_outlined, size: 32, color: AppColors.muted),
              SizedBox(height: 8),
              Text('Daftar barang akan tampil di sini.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      ],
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