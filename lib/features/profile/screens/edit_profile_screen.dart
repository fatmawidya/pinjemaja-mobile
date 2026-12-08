import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/core/utils/layout.dart';
import 'package:pinjem_aja_mobile/core/widgets/app_input.dart';
import 'package:pinjem_aja_mobile/features/profile/models/payment_options.dart';
import 'package:pinjem_aja_mobile/features/profile/models/profile.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/profile_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_service.dart';
import 'package:pinjem_aja_mobile/features/profile/services/region_service.dart';
import 'package:pinjem_aja_mobile/features/profile/widgets/profile_avatar.dart';
import 'package:pinjem_aja_mobile/features/profile/widgets/region_dropdowns.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;

const _maxAvatarBytes = 2 * 1024 * 1024;

String? _detectMime(Uint8List b) {
  if (b.length < 12) return null;
  if (b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
  if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
    return 'image/png';
  }
  if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return 'image/gif';
  if (b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
      b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

const _extByMime = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/gif': 'gif',
  'image/webp': 'webp',
};

String _normNumber(String s) => s.replaceAll(RegExp(r'[\s-]'), '');
String _normHolder(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.initial});

  final Profile initial;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  Profile get _initial => widget.initial;
  bool _closing = false;
  late final TextEditingController _email, _phone, _number, _holder, _street, _bio;

  String _provider = '';
  RegionNames? _region; // null = wilayah tidak diubah
  AvatarUpload? _pending;
  Map<String, List<String>> _serverErrors = {};

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: _initial.email);
    _phone = TextEditingController(text: _initial.phoneNumber);
    _number = TextEditingController(text: _initial.paymentNumber);
    _holder = TextEditingController(text: _initial.paymentHolder);
    _street = TextEditingController(text: _initial.streetAddress);
    _bio = TextEditingController(text: _initial.bio);
    _provider = _initial.paymentProvider;
  }

  @override
  void dispose() {
    for (final c in [_email, _phone, _number, _holder, _street, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  // ---------- perubahan ----------

  Map<String, String> _changes() {
    final p = _initial;
    final c = <String, String>{};

    final email = _email.text.trim().toLowerCase();
    if (email != p.email) c['email'] = email;
    final phone = _phone.text.trim();
    if (phone != p.phoneNumber) c['phone_number'] = phone;
    final bio = _bio.text.trim();
    if (bio != p.bio) c['bio'] = bio;
    final street = _street.text.trim();
    if (street != p.streetAddress) c['street_address'] = street;

    final number = _provider.isEmpty ? '' : _normNumber(_number.text);
    final holder = _provider.isEmpty ? '' : _normHolder(_holder.text);
    if (_provider != p.paymentProvider ||
        number != p.paymentNumber ||
        holder != p.paymentHolder) {
      c['payment_provider'] = _provider;
      c['payment_number'] = number;
      c['payment_holder'] = holder;
    }

    final r = _region;
    if (r != null &&
        (r.province != p.province ||
            r.city != p.city ||
            r.district != p.district ||
            r.subdistrict != p.subdistrict)) {
      c['province'] = r.province;
      c['city'] = r.city;
      c['district'] = r.district;
      c['subdistrict'] = r.subdistrict;
    }
    return c;
  }

  bool get _isDirty => _pending != null || _changes().isNotEmpty;

  // ---------- validator ----------

  String? _server(String key) {
    final l = _serverErrors[key];
    return (l == null || l.isEmpty) ? null : l.first;
  }

  void _clearServer(String key) {
    if (_serverErrors.containsKey(key)) {
      _serverErrors = Map.of(_serverErrors)..remove(key);
    }
  }

  String? _vEmail(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Email wajib diisi.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
      return 'Format email tidak valid.';
    }
    return _server('email');
  }

  String? _vPhone(String? v) {
    final s = (v ?? '').trim();
    if (s.isNotEmpty && !RegExp(r'^(\+62|62|0)8\d{8,11}$').hasMatch(s)) {
      return 'Nomor HP tidak valid (contoh: 081234567890).';
    }
    return _server('phone_number');
  }

  String? _vNumber(String? v) {
    if (_provider.isEmpty) return null;
    final s = _normNumber(v ?? '');
    if (s.isEmpty) return 'Nomor wajib diisi.';
    if (ewalletProviders.contains(_provider)) {
      if (!RegExp(r'^08\d{8,11}$').hasMatch(s)) {
        return 'Nomor e-wallet harus nomor HP (contoh: 081234567890).';
      }
    } else if (!RegExp(r'^\d{10,16}$').hasMatch(s)) {
      return 'Nomor rekening harus 10-16 digit angka.';
    }
    return _server('payment_number');
  }

  String? _vHolder(String? v) {
    if (_provider.isEmpty) return null;
    final s = _normHolder(v ?? '');
    if (s.isEmpty) return 'Nama pemilik wajib diisi.';
    if (!RegExp(r"^[A-Za-z .'-]{3,100}$").hasMatch(s)) {
      return 'Nama pemilik hanya huruf, minimal 3 karakter.';
    }
    return _server('payment_holder');
  }

  // ---------- avatar ----------

  Future<void> _pickAvatar() async {
    final messenger = ScaffoldMessenger.of(context);
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1080,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final mime = _detectMime(bytes);
    if (mime == null) {
      messenger.showSnackBar(const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Format foto harus JPG, PNG, WEBP, atau GIF.')));
      return;
    }
    if (bytes.length > _maxAvatarBytes) {
      messenger.showSnackBar(const SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Ukuran foto maksimal 2 MB.')));
      return;
    }
    if (!mounted) return;
    setState(() {
      _pending = AvatarUpload(
        bytes: bytes,
        filename: 'avatar.${_extByMime[mime]}',
        mimeType: mime,
      );
      _clearServer('avatar');
    });
  }

  Future<void> _removeAvatar() async {
    if (_pending != null) {
      setState(() => _pending = null);
      return;
    }
    final yes = await _confirm(
      title: 'Hapus foto profil?',
      body: 'Foto profilmu akan dihapus.',
      action: 'Hapus',
      danger: true,
    );
    if (yes != true || !mounted) return;
    final prof = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await prof.deleteAvatar();
    if (!ok && prof.error == null) return; // dibatalkan: akun berganti
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      backgroundColor: ok ? AppColors.secondary : AppColors.danger,
      content: Text(ok ? 'Foto profil dihapus.' : (prof.error ?? 'Gagal menghapus foto.')),
    ));
  }

  // ---------- simpan ----------

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final changes = _changes();
    if (changes.isEmpty && _pending == null) {
      _close();
      return;
    }

    final r = _region;
    if (r != null && r.province.isNotEmpty && r.city.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        backgroundColor: AppColors.danger,
        content: Text('Pilih kota/kabupaten, atau kembalikan provinsi seperti semula.'),
      ));
      return;
    }
    FocusScope.of(context).unfocus();

    final prof = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final ok = await prof.update(changes, avatar: _pending);
    if (!mounted) return;
    messenger.hideCurrentSnackBar();

    if (ok) {
      messenger.showSnackBar(const SnackBar(
          backgroundColor: AppColors.secondary,
          content: Text('Profil berhasil disimpan.')));
      _close();
      return;
    }
    if (prof.sessionExpired) {
      _close(); // MyProfileView yang mereset dan kembali ke login
      return;
    }
    // gagal tanpa error = dibatalkan karena akun berganti; layar ditutup guard
    if (prof.error == null && prof.fieldErrors.isEmpty) return;

    setState(() => _serverErrors = Map.of(prof.fieldErrors));
    _formKey.currentState!.validate();
    messenger.showSnackBar(SnackBar(
      backgroundColor: AppColors.danger,
      content: Text(prof.fieldErrors.isEmpty
          ? (prof.error ?? 'Gagal menyimpan profil.')
          : 'Periksa kembali data yang kamu masukkan.'),
    ));
  }

  // ---------- hapus akun ----------

  Future<void> _deleteAccount({required bool permanent}) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _PasswordDialog(permanent: permanent),
    );
    if (password == null || !mounted) return;

    final prof = context.read<ProfileProvider>();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final message =
        await prof.deleteAccount(password: password, permanent: permanent);

    if (message == null) {
      if (prof.error == null) return; // dibatalkan: akun berganti
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
          backgroundColor: AppColors.danger, content: Text(prof.error!)));
      return;
    }

    // Server sudah mengakhiri sesi; samakan status di klien.
    final ok = await auth.logout();
    if (!ok) await auth.checkSession();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
        backgroundColor: AppColors.secondary, content: Text(message)));
  }

  // ---------- dialog ----------

  Future<bool?> _confirm({
    required String title,
    required String body,
    required String action,
    bool danger = false,
  }) =>
      showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action,
                  style: TextStyle(
                      color: danger ? AppColors.danger : AppColors.primary,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final currentId =
        context.select<ProfileProvider, int?>((p) => p.profile?.userId);
    if (currentId != _initial.userId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
    }
    final isSaving = context.select<ProfileProvider, bool>((p) => p.isSaving);
    final avatarUrl =
        context.select<ProfileProvider, String?>((p) => p.profile?.avatarUrl);
    final dirty = _isDirty;
    final ewallet = ewalletProviders.contains(_provider);

    ImageProvider? avatarImage;
    if (_pending != null) {
      avatarImage = MemoryImage(_pending!.bytes);
    } else if (avatarUrl != null) {
      avatarImage = NetworkImage(avatarUrl);
    }

    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirm(
          title: 'Buang perubahan?',
          body: 'Perubahan yang belum disimpan akan hilang.',
          action: 'Buang',
          danger: true,
        );
        if (leave == true && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Edit Profil & Pengaturan')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            onChanged: () => setState(() {}),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                  sidePadding(context), 20, sidePadding(context), 32),
              children: [
                // avatar
                Center(
                  child: Hero(
                    tag: myAvatarHeroTag,
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: AppColors.primary,
                      backgroundImage: avatarImage,
                      child: avatarImage == null
                          ? Text(
                              _initial.username.isEmpty
                                  ? '?'
                                  : _initial.username[0].toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.white))
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: (isSaving || (_pending == null && avatarUrl == null))
                          ? null
                          : _removeAvatar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: Text(_pending != null ? 'Batalkan Foto' : 'Hapus Avatar'),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: isSaving ? null : _pickAvatar,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: const Text('Update Avatar'),
                    ),
                  ],
                ),
                if (_pending != null)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Foto baru akan tersimpan setelah menekan Simpan Profil.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppColors.muted)),
                  ),
                if (_server('avatar') != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_server('avatar')!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.danger)),
                  ),

                const FieldLabel('Email'),
                TextFormField(
                  controller: _email,
                  enabled: !isSaving,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: appInputDecoration('nama@email.com'),
                  validator: _vEmail,
                  onChanged: (_) => _clearServer('email'),
                ),

                const FieldLabel('Nomor Telepon'),
                TextFormField(
                  controller: _phone,
                  enabled: !isSaving,
                  keyboardType: TextInputType.phone,
                  decoration: appInputDecoration('081234567890'),
                  validator: _vPhone,
                  onChanged: (_) => _clearServer('phone_number'),
                ),

                // pembayaran dinamis
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.topCenter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const FieldLabel('Metode Pencairan'),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: _provider,
                                  decoration: appInputDecoration('Pilih metode...'),
                                  items: [
                                    const DropdownMenuItem(
                                        value: '', child: Text('Tidak ada')),
                                    for (final p in paymentProviders)
                                      DropdownMenuItem(value: p, child: Text(p)),
                                  ],
                                  onChanged: isSaving
                                      ? null
                                      : (v) => setState(() {
                                            _provider = v ?? '';
                                            if (_provider.isEmpty) {
                                              _number.clear();
                                              _holder.clear();
                                            }
                                            _clearServer('payment_number');
                                          }),
                                ),
                              ],
                            ),
                          ),
                          if (_provider.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FieldLabel(ewallet ? 'Nomor HP E-Wallet' : 'Nomor Rekening'),
                                  TextFormField(
                                    controller: _number,
                                    enabled: !isSaving,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(RegExp(r'[0-9 -]')),
                                    ],
                                    maxLength: 20,
                                    decoration: appInputDecoration(
                                      ewallet ? '081234567890' : '10-16 digit',
                                    ).copyWith(counterText: ''),
                                    validator: _vNumber,
                                    onChanged: (_) => _clearServer('payment_number'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (_provider.isNotEmpty) ...[
                        const FieldLabel('Atas Nama Rekening'),
                        TextFormField(
                          controller: _holder,
                          enabled: !isSaving,
                          textCapitalization: TextCapitalization.words,
                          decoration: appInputDecoration('Nama sesuai rekening/akun'),
                          validator: _vHolder,
                          onChanged: (_) => _clearServer('payment_holder'),
                        ),
                      ],
                    ],
                  ),
                ),

                // wilayah
                RegionDropdowns(
                  initialProvince: _initial.province,
                  initialCity: _initial.city,
                  initialDistrict: _initial.district,
                  initialSubdistrict: _initial.subdistrict,
                  onChanged: (r) => setState(() => _region = r),
                ),

                const FieldLabel('Alamat Jalan'),
                TextFormField(
                  controller: _street,
                  enabled: !isSaving,
                  maxLength: 300,
                  maxLines: 2,
                  decoration: appInputDecoration('Jl. Senopati No. 45, ...'),
                  validator: (_) => _server('street_address'),
                  onChanged: (_) => _clearServer('street_address'),
                ),

                const FieldLabel('Bio Singkat'),
                TextFormField(
                  controller: _bio,
                  enabled: !isSaving,
                  maxLength: 300,
                  maxLines: 4,
                  decoration: appInputDecoration('Ceritakan sedikit tentang dirimu...'),
                  validator: (_) => _server('bio'),
                  onChanged: (_) => _clearServer('bio'),
                ),

                if (_server('non_field_errors') != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_server('non_field_errors')!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.danger)),
                  ),

                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: (isSaving || !dirty) ? null : _save,
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Simpan Profil'),
                  ),
                ),

                // pengaturan akun
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pengaturan Akun',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.danger)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSaving
                                  ? null
                                  : () => _deleteAccount(permanent: false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                              ),
                              child: const Text('Nonaktifkan Akun'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isSaving
                                  ? null
                                  : () => _deleteAccount(permanent: true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: AppColors.white,
                              ),
                              child: const Text('Hapus Permanen'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.permanent});

  final bool permanent;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final permanent = widget.permanent;
    return AlertDialog(
      title: Text(permanent ? 'Hapus akun permanen?' : 'Nonaktifkan akun?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            permanent
                ? 'Akun dan seluruh datamu dihapus permanen dan tidak bisa dikembalikan.'
                : 'Kamu tidak bisa masuk lagi sampai akunmu diaktifkan kembali oleh admin.',
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            obscureText: _hide,
            autofocus: true,
            decoration: appInputDecoration(
              'Masukkan password untuk konfirmasi',
              suffix: IconButton(
                icon: Icon(
                    _hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20,
                    color: AppColors.muted),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        TextButton(
          onPressed: () {
            if (_controller.text.isEmpty) return;
            Navigator.pop(context, _controller.text);
          },
          child: Text(permanent ? 'Hapus Permanen' : 'Nonaktifkan',
              style: const TextStyle(
                  color: AppColors.danger, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}