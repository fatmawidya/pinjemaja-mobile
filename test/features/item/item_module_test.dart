import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/item/models/item.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_form_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_home_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_list_screen.dart';
import 'package:pinjem_aja_mobile/features/item/screens/my_items_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/services/auth_service.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_cache.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _sampleSummaryJson({
  String id = '012731fa-3acf-4dfe-a98d-f6b051a700b7',
  String name = 'Kamera Fujifilm',
  int price = 50000,
  String category = 'fotografi',
  String categoryDisplay = 'Fotografi',
  String city = 'Kota Depok',
  String status = 'tersedia',
  String displayStatus = 'tersedia',
  String? imageUrl,
  int ownerId = 1,
  String ownerUsername = 'jihyo',
}) {
  return {
    'id': id,
    'name': name,
    'price': price,
    'category': category,
    'category_display': categoryDisplay,
    'city': city,
    'status': status,
    'display_status': displayStatus,
    'image_url': imageUrl,
    'owner_id': ownerId,
    'owner_username': ownerUsername,
    'created_at': '2026-12-05T07:15:32+07:00',
  };
}

Map<String, dynamic> _sampleDetailJson({
  String id = '012731fa-3acf-4dfe-a98d-f6b051a700b7',
  String name = 'Kamera Fujifilm',
  bool isOwner = false,
  List<Map<String, dynamic>> images = const [],
}) {
  return {
    ..._sampleSummaryJson(id: id, name: name),
    'description': 'Kamera mirrorless kondisi mulus lengkap tas.',
    'condition': 'baik',
    'condition_display': 'Baik',
    'latitude': -6.36,
    'longitude': 106.83,
    'images': images,
    'owner': {
      'id': 1,
      'username': 'jihyo',
      'avatar_url': null,
      'city': 'Kota Depok',
    },
    'is_owner': isOwner,
    'updated_at': '2026-12-05T08:00:00+07:00',
  };
}

final _tinyPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _StubAuthService extends AuthService {
  _StubAuthService(this._user) : super(CookieRequest(), TokenStore());

  final Map<String, dynamic>? _user;

  @override
  Future<Map<String, dynamic>?> status() async => _user;
}

class _NoopProfileCache extends ProfileCache {
  @override
  Future<void> clearAll() async {}
}

void main() {
  group('Item models & formatting', () {
    test('formatRupiah memformat angka ribuan dengan titik', () {
      expect(formatRupiah(50000), 'Rp50.000');
      expect(formatRupiah(1500000), 'Rp1.500.000');
      expect(formatRupiah(500), 'Rp500');
    });

    test('ItemSummary.fromJson memparsing field dan fallback status/lokasi', () {
      final item = ItemSummary.fromJson({
        ..._sampleSummaryJson(city: '', displayStatus: 'pending'),
      });
      expect(item.city, 'Lokasi belum diatur');
      expect(item.statusLabel, 'Menunggu Konfirmasi');
      expect(item.isAvailable, isFalse);
      expect(item.formattedPrice, 'Rp50.000');

      final borrowed = ItemSummary.fromJson(
        _sampleSummaryJson(displayStatus: 'dipinjam'),
      );
      expect(borrowed.statusLabel, 'Terpinjam');
    });

    test('ItemDetail.fromJson memparsing images, owner, dan isOwner', () {
      final detail = ItemDetail.fromJson(
        _sampleDetailJson(
          isOwner: true,
          images: [
            {'id': 10, 'url': 'https://example.com/a.png', 'order': 0},
          ],
        ),
      );
      expect(detail.isOwner, isTrue);
      expect(detail.images.length, 1);
      expect(detail.images.first.id, 10);
      expect(detail.owner.username, 'jihyo');
      expect(detail.conditionDisplay, 'Baik');
    });
  });

  group('ItemService', () {
    test('fetchItems mengirim filter category/owner dan resolve relative image_url', () async {
      Uri? capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'status': true,
            'count': 1,
            'items': [
              _sampleSummaryJson(imageUrl: '/media/items/cam.png'),
            ],
          }),
          200,
        );
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );
      final items = await service.fetchItems(ownerId: 1, category: 'fotografi');

      expect(capturedUri?.path, '/api/items/');
      expect(capturedUri?.queryParameters['owner'], '1');
      expect(capturedUri?.queryParameters['category'], 'fotografi');
      expect(items.length, 1);
      expect(items.first.imageUrl, 'http://localhost:8000/media/items/cam.png');
    });

    test('fetchMyItems melempar ItemApiException 401 saat belum login', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({'status': false, 'message': 'Login diperlukan.'}),
          401,
        );
      });
      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      expect(
        () => service.fetchMyItems(),
        throwsA(
          isA<ItemApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });

    test('createItem multipart dan payment_info_required 403 ditangani benar', () async {
      var callCount = 0;
      String? capturedContentType;
      final client = MockClient((request) async {
        callCount++;
        if (callCount == 1) {
          return http.Response(
            jsonEncode({
              'status': false,
              'message': 'Lengkapi info pembayaran dulu.',
              'code': 'payment_info_required',
            }),
            403,
          );
        }
        capturedContentType = request.headers['content-type'];
        return http.Response(
          jsonEncode({
            'status': true,
            'message': 'Barang berhasil ditambahkan.',
            'item': _sampleDetailJson(),
          }),
          201,
        );
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await expectLater(
        () => service.createItem(
          name: 'Kamera',
          description: 'Bagus',
          category: 'fotografi',
          price: '50000',
          condition: 'baik',
        ),
        throwsA(
          isA<ItemApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.code, 'code', 'payment_info_required'),
        ),
      );

      final created = await service.createItem(
        name: 'Kamera',
        description: 'Bagus',
        category: 'fotografi',
        price: '50000',
        condition: 'baik',
        images: [
          ItemImageUpload(
            bytes: Uint8List.fromList([1, 2, 3]),
            filename: 'a.png',
            mimeType: 'image/png',
          ),
        ],
      );
      expect(created.name, 'Kamera Fujifilm');
      expect(capturedContentType, contains('multipart/form-data'));
    });

    test('updateItem dan deleteItem meneruskan error 409 item_locked', () async {
      final client = MockClient((request) async {
        if (request.method == 'DELETE' && request.url.path.contains('/images/')) {
          return http.Response(
            jsonEncode({'status': true, 'message': 'Foto berhasil dihapus.'}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'status': false,
            'message': 'Barang sedang dalam proses peminjaman.',
            'code': 'item_locked',
          }),
          409,
        );
      });
      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await expectLater(
        () => service.deleteItem('item-1'),
        throwsA(
          isA<ItemApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', 'item_locked'),
        ),
      );

      final msg = await service.deleteItemImage('item-1', 12);
      expect(msg, 'Foto berhasil dihapus.');
    });

    test('ItemService mengirim header Authorization Token saat tokenProvider diisi', () async {
      String? capturedAuth;
      String? capturedCookie;
      final client = MockClient((request) async {
        capturedAuth = request.headers['Authorization'];
        capturedCookie = request.headers['Cookie'] ?? request.headers['cookie'];
        return http.Response(
          jsonEncode({
            'status': true,
            'count': 1,
            'items': [_sampleSummaryJson()],
          }),
          200,
        );
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
        tokenProvider: () => 'abc123token',
      );
      final items = await service.fetchMyItems();

      expect(items.length, 1);
      expect(capturedAuth, 'Token abc123token');
      expect(capturedCookie, isNull);
    });

    test('ItemService memuat dan mengirim token dari TokenStore', () async {
      SharedPreferences.setMockInitialValues({'api_token': 'stored-token-123'});
      String? capturedAuth;
      String? capturedCookie;
      final client = MockClient((request) async {
        capturedAuth = request.headers['Authorization'];
        capturedCookie = request.headers['Cookie'] ?? request.headers['cookie'];
        return http.Response(
          jsonEncode({
            'status': true,
            'count': 1,
            'items': [_sampleSummaryJson()],
          }),
          200,
        );
      });

      final tokens = TokenStore();
      final service = ItemService(
        tokens,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );
      final items = await service.fetchMyItems();

      expect(items.length, 1);
      expect(capturedAuth, 'Token stored-token-123');
      expect(capturedCookie, isNull);
    });
  });

  group('Item screens widget tests', () {
    testWidgets('ItemListScreen memuat daftar, filter kategori, dan buka detail', (tester) async {
      final requestedCategories = <String?>[];
      final client = MockClient((request) async {
        if (request.url.path == '/api/items/') {
          final cat = request.url.queryParameters['category'];
          requestedCategories.add(cat);
          final items = cat == 'camping'
              ? [
                  _sampleSummaryJson(
                    id: 'item-2',
                    name: 'Tenda Dome',
                    category: 'camping',
                    categoryDisplay: 'Camping',
                  ),
                ]
              : [_sampleSummaryJson()];
          return http.Response(
            jsonEncode({'status': true, 'count': items.length, 'items': items}),
            200,
          );
        }
        if (request.url.path == '/api/items/item-2/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'message': 'OK',
              'item': _sampleDetailJson(id: 'item-2', name: 'Tenda Dome'),
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ItemListScreen(
            title: 'Item',
            icon: Icons.inventory_2_outlined,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kamera Fujifilm'), findsOneWidget);
      expect(find.text('Rp50.000 / hari'), findsOneWidget);

      await tester.tap(find.text('Camping'));
      await tester.pumpAndSettle();

      expect(requestedCategories, [null, 'camping']);
      expect(find.text('Tenda Dome'), findsOneWidget);

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();

      expect(find.byType(ItemDetailScreen), findsOneWidget);
      expect(find.text('Kamera mirrorless kondisi mulus lengkap tas.'), findsOneWidget);
    });

    testWidgets('MyItemsScreen menampilkan tombol Edit/Hapus dan prompt login saat 401', (tester) async {
      var loggedIn = false;
      final client = MockClient((request) async {
        if (!loggedIn) {
          return http.Response(
            jsonEncode({'status': false, 'message': 'Login diperlukan.'}),
            401,
          );
        }
        if (request.url.path == '/api/items/my/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 1,
              'items': [_sampleSummaryJson()],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await tester.pumpWidget(MaterialApp(home: MyItemsScreen(service: service)));
      await tester.pumpAndSettle();
      expect(find.text('Masuk dulu untuk mengelola etalase barangmu.'), findsOneWidget);

      loggedIn = true;
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: MyItemsScreen(service: service)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kamera Fujifilm'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      final myItemsNavBar = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(myItemsNavBar.selectedIndex, 4);
    });

    testWidgets('ItemFormScreen validasi harga/foto dan dialog payment_info_required', (tester) async {
      final client = MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/items/') {
          return http.Response(
            jsonEncode({
              'status': false,
              'message': 'Lengkapi info pembayaran di profilmu dulu.',
              'code': 'payment_info_required',
            }),
            403,
          );
        }
        return http.Response('{}', 404);
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ItemFormScreen(
            service: service,
            onPickImages: () async => [
              ItemImageUpload(
                bytes: _tinyPng,
                filename: 'sample.png',
                mimeType: 'image/png',
              ),
            ],
          ),
        ),
      );

      // Pilih 1 foto
      await tester.tap(find.text('+ Upload Foto Barang'));
      await tester.pumpAndSettle();
      expect(find.text('Foto Barang (1/5)'), findsOneWidget);

      // Validasi harga 0 ditolak
      await tester.enterText(
        find.byKey(const Key('item_name_field')),
        'Tenda Baru',
      );
      await tester.enterText(
        find.byKey(const Key('item_price_field')),
        '0',
      );
      await tester.enterText(
        find.byKey(const Key('item_description_field')),
        'Tenda 4 orang',
      );
      await tester.ensureVisible(find.byKey(const Key('item_category_field')));
      await tester.tap(find.byKey(const Key('item_category_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camping').last);
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Barang'),
        find.byType(SingleChildScrollView),
        const Offset(0, -150),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Barang'));
      await tester.pumpAndSettle();
      expect(find.text('Harga harus lebih dari 0.'), findsOneWidget);

      // Harga valid -> hit mock 403 payment_info_required -> dialog muncul
      await tester.enterText(
        find.byKey(const Key('item_price_field')),
        '75000',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Barang'));
      await tester.pumpAndSettle();
      expect(find.text('Info Pembayaran Diperlukan'), findsOneWidget);
    });

    testWidgets('ItemHomeScreen menampilkan section utama dan navigasi ke Rekomendasi Barang', (tester) async {
      final requestedCategories = <String?>[];
      final client = MockClient((request) async {
        if (request.url.path == '/api/items/') {
          final cat = request.url.queryParameters['category'];
          requestedCategories.add(cat);
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 1,
              'items': [_sampleSummaryJson()],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await tester.pumpWidget(
        MaterialApp(home: ItemHomeScreen(service: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('KATEGORI'), findsOneWidget);
      expect(find.text('PLATFORM BERBAGI BARANG BERBASIS KOMUNITAS'), findsOneWidget);
      expect(find.text('⛺'), findsOneWidget);
      expect(find.text('Olahraga'), findsOneWidget);
      expect(find.byType(Image), findsAtLeastNWidgets(1));
      expect(find.text('REKOMENDASI BARANG'), findsOneWidget);
      expect(find.text('Cara Pinjam di PinjemAja'), findsOneWidget);
      expect(find.text('Kamera Fujifilm'), findsOneWidget);

      await tester.ensureVisible(find.text('Lihat Semua'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Semua'));
      await tester.pumpAndSettle();

      expect(find.byType(ItemListScreen), findsOneWidget);
      expect(find.text('Semua Barang'), findsOneWidget);
      final listNavBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(listNavBar.selectedIndex, 0);
    });

    testWidgets('Dialog hapus barang menampilkan konfirmasi sesuai desain', (tester) async {
      var deleted = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/items/my/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': deleted ? 0 : 1,
              'items': deleted ? [] : [_sampleSummaryJson()],
            }),
            200,
          );
        }
        if (request.method == 'DELETE' && request.url.path.startsWith('/api/items/')) {
          deleted = true;
          return http.Response(
            jsonEncode({'status': true, 'message': 'Barang berhasil dihapus.'}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await tester.pumpWidget(MaterialApp(home: MyItemsScreen(service: service)));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus barang?'), findsOneWidget);
      expect(find.text('Ya, Hapus'), findsOneWidget);

      await tester.tap(find.text('Ya, Hapus'));
      await tester.pumpAndSettle();

      expect(deleted, isTrue);
      expect(find.text('Kamu belum punya barang.'), findsOneWidget);
    });

    testWidgets('ItemDetailScreen memeriksa sesi AuthProvider dan memperbarui tombol bawah', (tester) async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/items/item-1/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'message': 'OK',
              'item': _sampleDetailJson(id: 'item-1', isOwner: false),
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );
      final authProvider = AuthProvider(
        _StubAuthService({'id': 99, 'username': 'della'}),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TokenStore>(create: (_) => TokenStore()),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ],
          child: MaterialApp(
            home: ItemDetailScreen(itemId: 'item-1', service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(authProvider.isLoggedIn, isTrue);
      expect(find.text('Ajukan Pinjaman'), findsOneWidget);
      expect(find.text('Chat Pemilik'), findsOneWidget);
    });

    testWidgets('ItemDetailScreen saat 401 membersihkan token dan mengarahkan ke login tanpa retry', (tester) async {
      SharedPreferences.setMockInitialValues({'api_token': 'expired-token'});
      var callCount = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/api/items/item-1/') {
          callCount++;
          return http.Response(
            jsonEncode({'detail': 'Invalid token.'}),
            401,
          );
        }
        return http.Response('{}', 404);
      });

      final tokens = TokenStore();
      await tokens.ensureLoaded();
      final service = ItemService(
        tokens,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );
      final authProvider = AuthProvider(
        _StubAuthService({'id': 99, 'username': 'della'}),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TokenStore>.value(value: tokens),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ],
          child: MaterialApp(
            home: ItemDetailScreen(itemId: 'item-1', service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(callCount, 1);
      expect(tokens.hasToken, isFalse);
      expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
      expect(find.text('Masuk / Daftar'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsNothing);
    });

    testWidgets('ItemFormScreen saat 401 membersihkan token, menampilkan pesan sesi habis, dan membuka AuthScreen', (tester) async {
      SharedPreferences.setMockInitialValues({'api_token': 'expired-token'});
      var callCount = 0;
      final client = MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/items/') {
          callCount++;
          return http.Response(
            jsonEncode({'detail': 'Invalid token.'}),
            401,
          );
        }
        return http.Response('{}', 404);
      });

      final tokens = TokenStore();
      await tokens.ensureLoaded();
      final service = ItemService(
        tokens,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );
      final authProvider = AuthProvider(
        _StubAuthService(null),
        cache: _NoopProfileCache(),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TokenStore>.value(value: tokens),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ],
          child: MaterialApp(
            home: ItemFormScreen(
              service: service,
              onPickImages: () async => [
                ItemImageUpload(
                  bytes: _tinyPng,
                  filename: 'sample.png',
                  mimeType: 'image/png',
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('+ Upload Foto Barang'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('item_name_field')),
        'Tenda Baru',
      );
      await tester.enterText(
        find.byKey(const Key('item_price_field')),
        '75000',
      );
      await tester.enterText(
        find.byKey(const Key('item_description_field')),
        'Tenda 4 orang',
      );
      await tester.ensureVisible(find.byKey(const Key('item_category_field')));
      await tester.tap(find.byKey(const Key('item_category_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camping').last);
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Barang'),
        find.byType(SingleChildScrollView),
        const Offset(0, -150),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Barang'));
      await tester.pumpAndSettle();

      expect(callCount, 1);
      expect(tokens.hasToken, isFalse);
      expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
      expect(find.byType(AuthScreen), findsOneWidget);
    });

    testWidgets('ItemFormScreen mewajibkan foto, nama, kategori, harga, dan deskripsi', (tester) async {
      var callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        return http.Response('{}', 404);
      });
      final service = ItemService(
        null,
        httpClient: client,
        baseUrl: 'http://localhost:8000',
      );

      await tester.pumpWidget(
        MaterialApp(home: ItemFormScreen(service: service)),
      );

      // Kirim form kosong: semua field wajib harus menampilkan pesan error
      // dan tidak ada request yang terkirim ke server.
      await tester.dragUntilVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Barang'),
        find.byType(SingleChildScrollView),
        const Offset(0, -150),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Barang'));
      await tester.pumpAndSettle();

      expect(
        find.text('Foto barang wajib diunggah (minimal 1 foto).'),
        findsOneWidget,
      );
      expect(find.text('Nama barang wajib diisi.'), findsOneWidget);
      expect(find.text('Kategori wajib dipilih.'), findsOneWidget);
      expect(find.text('Harga wajib diisi.'), findsOneWidget);
      expect(find.text('Deskripsi wajib diisi.'), findsOneWidget);
      expect(callCount, 0);
    });
  });
}