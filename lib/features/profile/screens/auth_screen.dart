import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';

const _reservedUsernames = {'admin', 'root', 'administrator', 'pinjemaja'};

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.onAuthenticated});

  final VoidCallback? onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _isLogin = true;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  Map<String, List<String>> _serverErrors = {};

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _setMode(bool login) {
    if (_isLogin == login) return;
    setState(() {
      _isLogin = login;
      _serverErrors = {};
      _hidePassword = true;
      _hideConfirm = true;
    });
    _formKey.currentState?.reset();
    _username.clear();
    _email.clear();
    _password.clear();
    _confirm.clear();
  }

  String? _server(String key) {
    final list = _serverErrors[key];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  void _clearServer(String key) {
    if (_serverErrors.containsKey(key)) {
      _serverErrors = Map.of(_serverErrors)..remove(key);
    }
  }

  // ---- validator ----
  String? _vUsername(String? v) {
    final s = (v ?? '').trim();
    if (_isLogin) return s.isEmpty ? 'Username wajib diisi.' : null;
    if (s.isEmpty) return 'Username wajib diisi.';
    if (s.length < 4) return 'Username minimal 4 karakter.';
    if (s.length > 150) return 'Username maksimal 150 karakter.';
    if (!RegExp(r'^[\w.@+-]+$').hasMatch(s)) {
      return 'Hanya huruf, angka, dan @ . + - _';
    }
    if (_reservedUsernames.contains(s.toLowerCase())) {
      return 'Username ini tidak boleh dipakai.';
    }
    return _server('username');
  }

  String? _vEmail(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Email wajib diisi.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
      return 'Format email tidak valid.';
    }
    return _server('email');
  }

  String? _vPassword(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Password wajib diisi.';
    if (_isLogin) return null;
    if (s.length < 8) return 'Password minimal 8 karakter.';
    if (RegExp(r'^\d+$').hasMatch(s)) return 'Password tidak boleh angka semua.';
    return _server('password1');
  }

  String? _vConfirm(String? v) {
    if ((v ?? '').isEmpty) return 'Konfirmasi password wajib diisi.';
    if (v != _password.text) return 'Konfirmasi password tidak cocok.';
    return _server('password2');
  }

  // ---- submit ----
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    final ok = _isLogin
        ? await auth.login(_username.text.trim(), _password.text)
        : await auth.register(
            username: _username.text.trim(),
            email: _email.text.trim(),
            password1: _password.text,
            password2: _confirm.text,
          );

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (ok) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: AppColors.secondary,
        content: Text(_isLogin ? 'Berhasil masuk.' : 'Akun berhasil dibuat. Selamat datang!'),
      ));
      widget.onAuthenticated?.call();
      return;
    }

    setState(() => _serverErrors = Map.of(auth.fieldErrors));
    _formKey.currentState!.validate();
    messenger.showSnackBar(SnackBar(
      backgroundColor: AppColors.danger,
      content: Text(auth.fieldErrors.isEmpty
          ? (auth.error ?? 'Terjadi kesalahan.')
          : 'Periksa kembali data yang kamu masukkan.'),
    ));
  }

  // ---- UI ----
  InputDecoration _decoration(String hint, {Widget? suffix}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.text)),
      );

  Widget _passwordToggle(bool hidden, VoidCallback onTap) => IconButton(
        icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 20, color: AppColors.muted),
        onPressed: onTap,
      );

  Widget _tab(String label, bool selected, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.white : AppColors.muted)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>((a) => a.isLoading);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Pinjem Aja',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _isLogin ? 'Selamat Datang' : 'Daftar Akun Baru',
                      key: ValueKey(_isLogin),
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLogin
                        ? 'Pinjam Cepat & Terpercaya'
                        : 'Mulai pinjam & sewakan barang di sekitarmu',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.white),
                  ),
                  const SizedBox(height: 24),

                  // card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.border.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(children: [
                              _tab('Masuk', _isLogin, () => _setMode(true)),
                              _tab('Daftar', !_isLogin, () => _setMode(false)),
                            ]),
                          ),

                          _label('Username'),
                          TextFormField(
                            controller: _username,
                            enabled: !isLoading,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            decoration: _decoration('Username kamu'),
                            validator: _vUsername,
                            onChanged: (_) => _clearServer('username'),
                          ),

                          if (!_isLogin) ...[
                            _label('Email'),
                            TextFormField(
                              controller: _email,
                              enabled: !isLoading,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              decoration: _decoration('nama@email.com'),
                              validator: _vEmail,
                              onChanged: (_) => _clearServer('email'),
                            ),
                          ],

                          _label('Password'),
                          TextFormField(
                            controller: _password,
                            enabled: !isLoading,
                            obscureText: _hidePassword,
                            textInputAction:
                                _isLogin ? TextInputAction.done : TextInputAction.next,
                            onFieldSubmitted: (_) {
                              if (_isLogin) _submit();
                            },
                            decoration: _decoration(
                              'Password',
                              suffix: _passwordToggle(_hidePassword,
                                  () => setState(() => _hidePassword = !_hidePassword)),
                            ),
                            validator: _vPassword,
                            onChanged: (_) => _clearServer('password1'),
                          ),

                          if (!_isLogin) ...[
                            _label('Konfirmasi Password'),
                            TextFormField(
                              controller: _confirm,
                              enabled: !isLoading,
                              obscureText: _hideConfirm,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: _decoration(
                                'Ulangi password',
                                suffix: _passwordToggle(_hideConfirm,
                                    () => setState(() => _hideConfirm = !_hideConfirm)),
                              ),
                              validator: _vConfirm,
                              onChanged: (_) => _clearServer('password2'),
                            ),
                          ],

                          const SizedBox(height: 22),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed: isLoading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    _isLogin ? AppColors.primary : AppColors.accent,
                                foregroundColor:
                                    _isLogin ? AppColors.white : AppColors.primary,
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Text(_isLogin ? 'Masuk' : 'Daftar Akun'),
                            ),
                          ),

                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              _isLogin ? 'Belum punya akun?' : 'Sudah punya akun?',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.muted),
                            ),
                          ),
                          Center(
                            child: TextButton(
                              onPressed:
                                  isLoading ? null : () => _setMode(!_isLogin),
                              child: Text(
                                _isLogin ? 'Daftar Akun Baru' : 'Login di sini',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
