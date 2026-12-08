import 'package:pinjem_aja_mobile/features/chat/screens/chat_sign_in.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/profile_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/services/auth_service.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_service.dart';
import 'package:pinjem_aja_mobile/features/transaction/services/api_client.dart';
import 'menu.dart';

void main() {
  runApp(const MyApp());
}

class AppColors {
    static const primary    = Color(0xFF0C3B2E);
    static const secondary  = Color(0xFF6D9773);
    static const accent     = Color(0xFFFFBA00);
    static const warm       = Color(0xFFB8A52A);
    static const background = Color(0xFFF8F6F0);
    static const white      = Color(0xFFFFFFFF);
    static const text       = Color(0xFF1F2A24);
    static const muted      = Color(0xFF6B746E);
    static const border     = Color(0xFFE3E5DF);
    static const danger = Color(0xFFC81010);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<CookieRequest>(create: (_) => CookieRequest()),
        Provider<TokenStore>(create: (_) => TokenStore()),
        ProxyProvider<TokenStore, ApiClient>(
          update: (_, tokenStore, _) => ApiClient(tokenStore),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            AuthService(
              context.read<CookieRequest>(),
              context.read<TokenStore>(),
            ),
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ChatInboxProvider>(
          create: (context) => ChatInboxProvider(
            ChatService(context.read<TokenStore>()),
          ),
          update: (context, auth, previous) {
            final inbox =
                previous ??
                ChatInboxProvider(
                  ChatService(context.read<TokenStore>()),
                );
            final id = auth.user?['id'];
            inbox.syncUser(auth.isLoggedIn && id is int ? id : null);
            return inbox;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (context) =>
              ProfileProvider(ProfileService(context.read<TokenStore>())),
          update: (context, auth, previous) {
            final provider = previous ??
                ProfileProvider(ProfileService(context.read<TokenStore>()));
            final id = auth.user?['id'];
            provider.syncUser(auth.isLoggedIn && id is num ? id.toInt() : null);
            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: 'PinjemAja',
        theme: ThemeData(
          colorScheme: .fromSeed(
            seedColor: AppColors.primary,
            primary: AppColors.primary,
            secondary: AppColors.secondary,
            tertiary: AppColors.accent,
            surface: AppColors.background,
          ),
          scaffoldBackgroundColor: AppColors.background,
          fontFamily: 'Poppins',

          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            elevation: 0,
            centerTitle: true,
            titleTextStyle: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.white,
            ),
          ),

          // card
          cardTheme: CardThemeData(
            color: AppColors.white,
            elevation: 2,
            shadowColor: AppColors.primary.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
          ),

          // button
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // navbar
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: AppColors.white,
            indicatorColor: AppColors.accent.withValues(alpha: 0.25),
            labelTextStyle: WidgetStateProperty.all(
              const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        home: const ChatSessionListener(child: MyHomePage()),
      ),
    );
  }
}
