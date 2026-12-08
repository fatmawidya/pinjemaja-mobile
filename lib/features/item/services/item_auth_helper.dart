import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';
import 'package:pinjem_aja_mobile/main.dart';
import 'package:provider/provider.dart';

/// Membaca dependency dari Provider secara aman (mengembalikan null di test terisolasi).
T? tryReadItemDependency<T>(BuildContext context, {bool listen = false}) {
  try {
    return Provider.of<T>(context, listen: listen);
  } catch (_) {
    return null;
  }
}

/// Membuat [ItemService] memakai [TokenStore] dari tree bila [existing] null.
ItemService resolveItemService(BuildContext context, ItemService? existing) {
  return existing ?? ItemService(tryReadItemDependency<TokenStore>(context));
}

/// Memastikan sesi auth diperiksa sekali saat status masih [AuthStatus.unknown].
void ensureItemAuthChecked(BuildContext context) {
  final auth = tryReadItemDependency<AuthProvider>(context);
  if (auth != null && auth.status == AuthStatus.unknown) {
    auth.checkSession();
  }
}

/// Menghapus token kedaluwarsa dan menyinkronkan [AuthProvider] tanpa retry.
Future<void> clearItemAuthSession(BuildContext context) async {
  final tokens = tryReadItemDependency<TokenStore>(context);
  final auth = tryReadItemDependency<AuthProvider>(context);
  if (tokens != null) {
    await tokens.clear();
  }
  if (auth != null) {
    await auth.checkSession();
  }
}

/// Membuka [AuthScreen] dan otomatis menutup route saat login berhasil.
Future<bool> openItemAuthScreen(
  BuildContext context, {
  String? notice,
}) async {
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => _ItemAuthGate(notice: notice)),
  );
  return result == true;
}

/// Menangani respons 401: bersihkan sesi, tampilkan pesan sesi habis, lalu arahkan ke login.
Future<bool> handleItemUnauthorized(
  BuildContext context, {
  String? message,
  bool openLogin = true,
}) async {
  await clearItemAuthSession(context);
  if (!context.mounted) return false;
  final text = (message != null && message.trim().isNotEmpty)
      ? message
      : 'Sesi berakhir. Silakan masuk lagi.';
  if (!openLogin) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), backgroundColor: AppColors.danger),
      );
    return false;
  }
  return openItemAuthScreen(context, notice: text);
}

class _ItemAuthGate extends StatefulWidget {
  const _ItemAuthGate({this.notice});

  final String? notice;

  @override
  State<_ItemAuthGate> createState() => _ItemAuthGateState();
}

class _ItemAuthGateState extends State<_ItemAuthGate> {
  bool _popped = false;

  @override
  Widget build(BuildContext context) {
    final auth = tryReadItemDependency<AuthProvider>(context, listen: true);
    if (auth != null && auth.isLoggedIn && !_popped) {
      _popped = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    }
    final notice = widget.notice;
    return Material(
      color: AppColors.primary,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: Row(
                children: [
                  const BackButton(color: AppColors.white),
                  if (notice != null && notice.isNotEmpty)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          notice,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Expanded(child: AuthScreen()),
        ],
      ),
    );
  }
}
