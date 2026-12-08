import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;
import 'package:pinjem_aja_mobile/features/item/screens/my_items_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/models/profile.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/profile_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/edit_profile_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/widgets/profile_avatar.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

class MyProfileView extends StatefulWidget {
  const MyProfileView({super.key});

  @override
  State<MyProfileView> createState() => _MyProfileViewState();
}

class _MyProfileViewState extends State<MyProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProfileProvider>().load();
    });
  }

  Future<void> _logout() async {
    final auth = context.read<AuthProvider>();
    final profile = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context); // diambil sebelum await
    final ok = await auth.logout();
    if (ok) {
      profile.clear();
    } else {
      messenger.showSnackBar(SnackBar(
        backgroundColor: AppColors.danger,
        content: Text(auth.error ?? 'Tidak dapat keluar. Periksa koneksimu.'),
      ));
    }
  }

  void _openMyItems() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MyItemsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prof = context.watch<ProfileProvider>();

    // Sesi habis di server: kembali ke layar login
    if (prof.sessionExpired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProfileProvider>().clear();
        context.read<AuthProvider>().checkSession();
      });
    }

    final profile = prof.profile;

    Widget body;
    if (profile == null && prof.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (profile == null) {
      body = _ErrorState(
        message: prof.error ?? 'Profil belum dimuat.',
        onRetry: () => context.read<ProfileProvider>().load(),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => context.read<ProfileProvider>().load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (prof.isLoading) const LinearProgressIndicator(minHeight: 2),
            if (prof.isStale && !prof.isLoading) ...[
              _OfflineBanner(lastSynced: prof.lastSynced),
              const SizedBox(height: 12),
            ],
            if (prof.refreshError != null) ...[
              _ErrorBanner(
                message: prof.refreshError!,
                onRetry: () => context.read<ProfileProvider>().load(),
              ),
              const SizedBox(height: 12),
            ],
            _HeaderCard(
              profile: profile,
              onEdit: () {
                if (prof.isStale) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text(
                        'Tidak bisa mengedit saat offline. Tarik layar untuk memuat ulang.'),
                  ));
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EditProfileScreen(initial: profile),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            if (prof.isStale)
              const _OfflineHiddenNote()
            else ...[
              _SectionCard(
                title: 'Kontak & Metode Pembayaran',
                rows: [
                  _Row('Nomor Telepon', _orDash(profile.phoneNumber)),
                  _Row(
                    'Rekening Pencairan',
                    profile.hasPaymentInfo
                        ? '${profile.paymentProvider} • ${profile.paymentNumber}'
                        : 'Belum diisi',
                  ),
                  _Row('Atas Nama', _orDash(profile.paymentHolder)),
                ],
              ),
              const SizedBox(height: 12),
              _AddressCard(profile: profile),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _openMyItems,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('Etalase Barang Saya',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _logout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: AppColors.white,
                ),
                child: const Text('Keluar'),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: body,
    );
  }
}

String _orDash(String v) => v.trim().isEmpty ? '-' : v;

// ---------- widget kecil ----------

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.profile, required this.onEdit});

  final Profile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ProfileAvatar(
              username: profile.username,
              imageUrl: profile.avatarUrl,
              radius: 30,
              heroTag: myAvatarHeroTag,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.username,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text)),
                  if (profile.email.isNotEmpty)
                    Text(profile.email,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 16, color: AppColors.accent),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          profile.hasRating
                              ? '${profile.rating.toStringAsFixed(1)} Rating Pemilik'
                              : 'Belum ada rating',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                  if (profile.joined != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Bergabung ${_months[profile.joined!.month - 1]} ${profile.joined!.year}',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: onEdit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              child: const Text('Edit Profil'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row {
  const _Row(this.label, this.value);
  final String label;
  final String value;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
            const SizedBox(height: 10),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(r.label,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.muted)),
                    ),
                    Expanded(
                      flex: 6,
                      child: Text(r.value,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.profile});

  final Profile profile;

  String _join(List<String> parts) =>
      parts.where((p) => p.trim().isNotEmpty).join(', ');

  @override
  Widget build(BuildContext context) {
    final region = _join([profile.province, profile.city]);
    final detail = _join([
      if (profile.district.isNotEmpty) 'Kec. ${profile.district}',
      if (profile.subdistrict.isNotEmpty) 'Kel. ${profile.subdistrict}',
    ]);
    final hasAddress =
        region.isNotEmpty || detail.isNotEmpty || profile.streetAddress.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Alamat Lengkap & Bio',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
            const SizedBox(height: 10),
            if (!hasAddress)
              const Text('Alamat belum diisi.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
            if (region.isNotEmpty)
              Text(region,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text)),
            if (detail.isNotEmpty)
              Text(detail,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.muted)),
            if (profile.streetAddress.isNotEmpty)
              Text(profile.streetAddress,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.muted)),
            const Divider(height: 24, color: AppColors.border),
            Text(
              profile.bio.isEmpty ? 'Belum ada bio.' : profile.bio,
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ],
        ),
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
            const Icon(Icons.cloud_off_outlined,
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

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
            child: Text(
              '$message Data yang tampil mungkin belum terbaru.',
              style: const TextStyle(fontSize: 11, color: AppColors.text),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

String _ago(DateTime? t) {
  if (t == null) return 'sebelumnya';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.lastSynced});

  final DateTime? lastSynced;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.2),
        border: Border.all(color: AppColors.accent),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined,
              size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode offline. Menampilkan data tersimpan (diperbarui ${_ago(lastSynced)}). Tarik layar untuk memuat ulang.',
              style: const TextStyle(fontSize: 11, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineHiddenNote extends StatelessWidget {
  const _OfflineHiddenNote();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.lock_outline, size: 18, color: AppColors.muted),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Data kontak, rekening, dan alamat hanya tampil saat online.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}