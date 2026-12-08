import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/services/auth_service.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_cache.dart';
import 'package:pinjem_aja_mobile/features/search/models/search_filter.dart';
import 'package:pinjem_aja_mobile/features/search/models/search_item.dart';
import 'package:pinjem_aja_mobile/features/search/screens/search_screen.dart';
import 'package:pinjem_aja_mobile/features/search/services/search_service.dart';
import 'package:pinjem_aja_mobile/features/search/widgets/search_item_card.dart';
import 'package:provider/provider.dart';

class _FakeTokenStore extends TokenStore {
  String? _memToken;
  bool ensureLoadedCalled = false;
  bool clearCalled = false;

  _FakeTokenStore([this._memToken]);

  @override
  bool get hasToken => _memToken != null && _memToken!.isNotEmpty;

  @override
  Map<String, String> get authHeaders =>
      hasToken ? {'Authorization': 'Token $_memToken'} : const {};

  @override
  Future<void> ensureLoaded() async {
    ensureLoadedCalled = true;
  }

  @override
  Future<void> save(String token) async {
    _memToken = token;
  }

  @override
  Future<void> clear() async {
    clearCalled = true;
    _memToken = null;
  }
}

class _NoopProfileCache extends ProfileCache {
  @override
  Future<void> clearAll() async {}
}

class _StubAuthService extends AuthService {
  _StubAuthService([TokenStore? tokens])
      : _stubTokens = tokens ?? _FakeTokenStore(),
        super(CookieRequest(), tokens ?? _FakeTokenStore());

  final TokenStore _stubTokens;

  @override
  Future<Map<String, dynamic>?> status() async {
    await _stubTokens.ensureLoaded();
    return _stubTokens.hasToken ? {'id': 10, 'username': 'celine'} : null;
  }

  @override
  Future<void> logout() async {
    await _stubTokens.clear();
  }
}

void main() {
  group('SearchFilter & SearchItem models', () {
    test('toQueryParameters membangun query sesuai spesifikasi DRF', () {
      const filter = SearchFilter(
        query: 'Switch',
        categories: ['game', 'elektronik'],
        locations: ['Jakarta Selatan'],
        customLocation: 'Depok',
        nearbyOnly: true,
        conditions: ['baik'],
        minPrice: 10000,
        maxPrice: 50000,
        sort: 'price_asc',
      );

      final params = filter.toQueryParameters();
      expect(params['q'], 'Switch');
      expect(params['category'], 'game,elektronik');
      expect(params['location'], 'Jakarta Selatan,Depok');
      expect(params['nearby'], '1');
      expect(params['condition'], 'baik');
      expect(params['min_price'], '10000');
      expect(params['max_price'], '50000');
      expect(params['sort'], 'price_asc');
      expect(filter.activeFilterCount, 8);
      expect(filter.resetAll().hasAnyFilter, isFalse);
    });

    test('SearchItem.fromJson memparsing data publik dan fallback rupiah', () {
      final item = SearchItem.fromJson({
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'name': 'Nintendo Switch OLED',
        'description': 'Lengkap dengan dock',
        'category': 'game',
        'category_display': 'Game',
        'price': 30000,
        'location': 'Jakarta Selatan',
        'condition': 'baik',
        'condition_display': 'Baik',
        'status': 'tersedia',
      });

      expect(item.formattedPrice, 'Rp30.000');
      expect(item.statusDisplay, 'Tersedia');
      expect(item.isAvailable, isTrue);
    });
  });

  group('SearchService', () {
    test('searchItems dan fetchFilterOptions memparsing JSON DRF', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Bandung', 'Jakarta Selatan'],
              'user_city': 'Jakarta Selatan',
              'categories': [
                {'code': 'game', 'label': 'Game'},
              ],
              'conditions': [
                {'code': 'baik', 'label': 'Baik'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/search/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 1,
              'user_city': 'Jakarta Selatan',
              'items': [
                {
                  'id': 'abc-1',
                  'name': 'Nintendo Switch OLED',
                  'description': 'Konsol mulus',
                  'category': 'game',
                  'category_display': 'Game',
                  'price': 30000,
                  'formatted_price': 'Rp30.000',
                  'location': 'Jakarta Selatan',
                  'condition': 'baik',
                  'condition_display': 'Baik',
                  'status': 'tersedia',
                  'status_display': 'Tersedia',
                  'is_available': true,
                  'image_url': '/media/items/switch.jpg',
                  'owner_username': 'celine',
                },
              ],
              'history': [
                {'id': 1, 'keyword': 'switch'},
              ],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      final options = await service.fetchFilterOptions();
      expect(options.locations, contains('Jakarta Selatan'));
      expect(options.userCity, 'Jakarta Selatan');

      final result =
          await service.searchItems(const SearchFilter(query: 'switch'));
      expect(result.count, 1);
      expect(
        result.items.first.imageUrl,
        'http://localhost:8000/media/items/switch.jpg',
      );
      expect(result.history.first.keyword, 'switch');
    });

    test(
        'searchItems, fetchFilterOptions, dan deleteHistory mengirim header Authorization dari TokenStore',
        () async {
      final capturedAuthHeaders = <String, String?>{};
      final fakeTokens = _FakeTokenStore('fake-token-123');
      final mockClient = MockClient((request) async {
        capturedAuthHeaders['${request.method} ${request.url.path}'] =
            request.headers['Authorization'];
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Depok'],
              'user_city': 'Depok',
              'categories': [],
              'conditions': [],
            }),
            200,
          );
        }
        if (request.method == 'DELETE') {
          return http.Response(
            jsonEncode({'status': true, 'history': []}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'status': true,
            'count': 0,
            'user_city': 'Depok',
            'items': [],
            'history': [],
          }),
          200,
        );
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await service.fetchFilterOptions(tokenStore: fakeTokens);
      final res = await service.searchItems(
        const SearchFilter(nearbyOnly: true),
        tokenStore: fakeTokens,
      );
      await service.deleteHistory(7, tokenStore: fakeTokens);
      await service.clearHistory(tokenStore: fakeTokens);

      expect(fakeTokens.ensureLoadedCalled, isTrue);
      expect(
        capturedAuthHeaders['GET /api/search/locations/'],
        'Token fake-token-123',
      );
      expect(capturedAuthHeaders['GET /api/search/'], 'Token fake-token-123');
      expect(
        capturedAuthHeaders['DELETE /api/search/history/7/'],
        'Token fake-token-123',
      );
      expect(
        capturedAuthHeaders['DELETE /api/search/history/clear/'],
        'Token fake-token-123',
      );
      expect(res.userCity, 'Depok');
    });

    test('deleteHistory melempar SearchException 401 saat belum login',
        () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'Authentication credentials were not provided.'}),
          401,
        );
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await expectLater(
        service.deleteHistory(1),
        throwsA(
          isA<SearchException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });

    test('clearHistory dan deleteHistory menerima respons 204 body kosong',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'DELETE');
        return http.Response('', 204);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await expectLater(service.clearHistory(), completes);
      final remaining = await service.deleteHistory(5);
      expect(remaining, isEmpty);
    });

    test('searchItems melempar SearchException pada respons 400 dan HTML 502',
        () async {
      final badRequestClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': false,
            'message': 'Parameter filter harga tidak valid.',
            'errors': {
              'max_price': ['Harga maksimum harus >= minimum.'],
            },
          }),
          400,
        );
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: badRequestClient,
      );

      await expectLater(
        service.searchItems(
          const SearchFilter(minPrice: 50000, maxPrice: 10000),
        ),
        throwsA(
          isA<SearchException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );

      final htmlErrorClient = MockClient((request) async {
        return http.Response('<html>Bad Gateway</html>', 502);
      });
      final htmlService = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: htmlErrorClient,
      );

      await expectLater(
        htmlService.searchItems(const SearchFilter()),
        throwsA(
          isA<SearchException>().having((e) => e.statusCode, 'statusCode', 502),
        ),
      );
    });
  });

  group('SearchScreen widget & integration tests', () {
    testWidgets('menampilkan daftar barang, riwayat, dan empty state',
        (tester) async {
      var returnEmpty = false;
      final capturedQueries = <Map<String, String>>[];

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Jakarta Selatan', 'Depok'],
              'user_city': 'Jakarta Selatan',
              'categories': [
                {'code': 'game', 'label': 'Game'},
                {'code': 'elektronik', 'label': 'Elektronik'},
              ],
              'conditions': [
                {'code': 'baru', 'label': 'Baru'},
                {'code': 'baik', 'label': 'Baik'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/search/history/clear/') {
          return http.Response(
            jsonEncode({'status': true, 'history': []}),
            200,
          );
        }

        if (request.url.path == '/api/search/') {
          capturedQueries.add(request.url.queryParameters);
          if (returnEmpty) {
            return http.Response(
              jsonEncode({
                'status': true,
                'count': 0,
                'items': [],
                'history': [],
              }),
              200,
            );
          }

          return http.Response(
            jsonEncode({
              'status': true,
              'count': 1,
              'user_city': 'Jakarta Selatan',
              'items': [
                {
                  'id': 'item-1',
                  'name': 'Nintendo Switch OLED',
                  'description': 'Lengkap dock',
                  'category': 'game',
                  'category_display': 'Game',
                  'price': 30000,
                  'formatted_price': 'Rp30.000',
                  'location': 'Jakarta Selatan',
                  'condition': 'baik',
                  'condition_display': 'Baik',
                  'status': 'tersedia',
                  'status_display': 'Tersedia',
                  'is_available': true,
                  'image_url': null,
                  'owner_username': 'celine',
                },
              ],
              'history': [
                {'id': 7, 'keyword': 'proyektor'},
              ],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SearchScreen(
            title: 'Search',
            icon: Icons.search,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cari Barang'), findsOneWidget);
      expect(find.text('Nintendo Switch OLED'), findsOneWidget);
      expect(find.text('Rp30.000 / hari'), findsOneWidget);
      expect(find.text('Pencarian Terakhir'), findsOneWidget);
      expect(find.text('proyektor'), findsOneWidget);

      // Buka bottom sheet Filter Barang dan terapkan kondisi 'Baik'
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Filter Barang'), findsOneWidget);

      await tester.dragUntilVisible(
        find.text('Baik'),
        find.byType(ListView).last,
        const Offset(0, -150),
      );
      await tester.tap(find.text('Baik'));
      await tester.pump();

      returnEmpty = true;
      await tester.tap(find.text('Terapkan Filter'));
      await tester.pumpAndSettle();

      expect(capturedQueries.last['condition'], 'baik');
      expect(find.text('Barang Tidak Ditemukan'), findsOneWidget);
      expect(find.text('Reset Semua Filter'), findsOneWidget);
    });

    testWidgets('tap kartu barang membuka ItemDetailScreen dengan itemId benar',
        (tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Depok'],
              'user_city': null,
              'categories': [
                {'code': 'game', 'label': 'Game'},
              ],
              'conditions': [
                {'code': 'baik', 'label': 'Baik'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/search/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 1,
              'user_city': null,
              'items': [
                {
                  'id': 'uuid-item-42',
                  'name': 'Kamera Sony A6400',
                  'description': 'Siap pakai',
                  'category': 'fotografi',
                  'category_display': 'Fotografi',
                  'price': 55000,
                  'formatted_price': 'Rp55.000',
                  'location': 'Depok',
                  'condition': 'baik',
                  'condition_display': 'Baik',
                  'status': 'tersedia',
                  'status_display': 'Tersedia',
                  'is_available': true,
                  'image_url': null,
                  'owner_username': 'della',
                },
              ],
              'history': [],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SearchScreen(
            title: 'Search',
            icon: Icons.search,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kamera Sony A6400'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final detailFinder = find.byType(ItemDetailScreen);
      expect(detailFinder, findsOneWidget);
      final detailWidget = tester.widget<ItemDetailScreen>(detailFinder);
      expect(detailWidget.itemId, 'uuid-item-42');
    });

    testWidgets('logout AuthProvider membersihkan riwayat dan kota pengguna',
        (tester) async {
      final authProvider = AuthProvider(_StubAuthService())
        ..status = AuthStatus.loggedIn
        ..user = {'id': 10, 'username': 'celine'};

      final mockClient = MockClient((request) async {
        final loggedIn = authProvider.isLoggedIn;
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Depok'],
              'user_city': loggedIn ? 'Depok' : null,
              'categories': [
                {'code': 'game', 'label': 'Game'},
              ],
              'conditions': [
                {'code': 'baik', 'label': 'Baik'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/search/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 0,
              'user_city': loggedIn ? 'Depok' : null,
              'items': [],
              'history': loggedIn
                  ? [
                      {'id': 9, 'keyword': 'switch'},
                    ]
                  : [],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MaterialApp(
            home: SearchScreen(
              title: 'Search',
              icon: Icons.search,
              service: service,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pencarian Terakhir'), findsOneWidget);
      expect(find.text('switch'), findsOneWidget);

      await authProvider.logout();
      await tester.pumpAndSettle();

      expect(find.text('Pencarian Terakhir'), findsNothing);
      expect(find.text('switch'), findsNothing);
    });

    testWidgets(
        'SearchItemCard menampilkan banner status hanya saat tidak tersedia sesuai Figma',
        (tester) async {
      const availableItem = SearchItem(
        id: '1',
        name: 'Nintendo Switch OLED',
        description: 'Mulus',
        category: 'game',
        categoryDisplay: 'Game',
        price: 35000,
        formattedPrice: 'Rp35.000',
        location: 'Jakarta Selatan',
        condition: 'baik',
        conditionDisplay: 'Baik',
        status: 'tersedia',
        statusDisplay: 'Tersedia',
        isAvailable: true,
      );
      const pendingItem = SearchItem(
        id: '2',
        name: 'Meta Quest 3 VR',
        description: 'Lengkap',
        category: 'game',
        categoryDisplay: 'Game',
        price: 30000,
        formattedPrice: 'Rp30.000',
        location: 'Jakarta Selatan',
        condition: 'baru',
        conditionDisplay: 'Baru',
        status: 'pending',
        statusDisplay: 'Menunggu Konfirmasi',
        isAvailable: false,
      );
      const borrowedItem = SearchItem(
        id: '3',
        name: 'Proyektor Mini HY300',
        description: 'HD',
        category: 'elektronik',
        categoryDisplay: 'Elektronik',
        price: 20000,
        formattedPrice: 'Rp20.000',
        location: 'Jakarta Selatan',
        condition: 'baik',
        conditionDisplay: 'Baik',
        status: 'dipinjam',
        statusDisplay: 'Terpinjam',
        isAvailable: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: const [
                SizedBox(
                  width: 180,
                  height: 236,
                  child: SearchItemCard(item: availableItem),
                ),
                SizedBox(
                  width: 180,
                  height: 236,
                  child: SearchItemCard(item: pendingItem),
                ),
                SizedBox(
                  width: 180,
                  height: 236,
                  child: SearchItemCard(item: borrowedItem),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Tersedia'), findsNothing);
      expect(find.text('Sedang diproses'), findsOneWidget);
      expect(find.text('Sedang dipinjam'), findsOneWidget);
      expect(find.text('Rp35.000 / hari'), findsOneWidget);
    });

    testWidgets(
        'grid SearchScreen tidak overflow pada lebar 320px dengan TextScaler 1.3x',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Jakarta Selatan'],
              'user_city': null,
              'categories': [
                {'code': 'game', 'label': 'Game'},
                {'code': 'elektronik', 'label': 'Elektronik'},
              ],
              'conditions': [
                {'code': 'baik', 'label': 'Baik'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/search/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 2,
              'user_city': null,
              'items': [
                {
                  'id': 'ov-1',
                  'name': 'Nintendo Switch OLED 64GB Edisi Spesial Lengkap',
                  'description': 'Lengkap dengan dock dan kabel HDMI',
                  'category': 'game',
                  'category_display': 'Game',
                  'price': 35000,
                  'formatted_price': 'Rp35.000',
                  'location': 'Jakarta Selatan',
                  'condition': 'baik',
                  'condition_display': 'Baik',
                  'status': 'tersedia',
                  'status_display': 'Tersedia',
                  'is_available': true,
                  'image_url': null,
                  'owner_username': 'celine',
                },
                {
                  'id': 'ov-2',
                  'name': 'Proyektor Mini HY300 HD Portable Wifi',
                  'description': 'Proyektor mini HD',
                  'category': 'elektronik',
                  'category_display': 'Elektronik',
                  'price': 20000,
                  'formatted_price': 'Rp20.000',
                  'location': 'Jakarta Selatan',
                  'condition': 'baru',
                  'condition_display': 'Baru',
                  'status': 'dipinjam',
                  'status_display': 'Terpinjam',
                  'is_available': false,
                  'image_url': null,
                  'owner_username': 'della',
                },
              ],
              'history': [],
            }),
            200,
          );
        }

        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: SearchScreen(
            title: 'Search',
            icon: Icons.search,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Nintendo Switch OLED 64GB Edisi Spesial Lengkap'),
        findsOneWidget,
      );
      expect(find.text('Sedang dipinjam'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'respons 401 pada pencarian menampilkan pesan sesi habis tanpa retry dan membersihkan token',
        (tester) async {
      var searchCalls = 0;
      var loginTapped = false;
      final fakeTokens = _FakeTokenStore('expired-token');
      final authProvider = AuthProvider(
        _StubAuthService(fakeTokens),
        cache: _NoopProfileCache(),
      )
        ..status = AuthStatus.loggedIn
        ..user = {'id': 10, 'username': 'celine'};

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({'status': false, 'message': 'Token tidak valid.'}),
            401,
          );
        }
        if (request.url.path == '/api/search/') {
          searchCalls++;
          if (request.headers.containsKey('Authorization')) {
            return http.Response(
              jsonEncode({'status': false, 'message': 'Token tidak valid.'}),
              401,
            );
          }
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 1,
              'user_city': null,
              'items': [
                {
                  'id': 'pub-1',
                  'name': 'Tenda Dome 4P',
                  'description': 'Siap pakai',
                  'category': 'camping',
                  'category_display': 'Camping',
                  'price': 25000,
                  'formatted_price': 'Rp25.000',
                  'location': 'Bandung',
                  'condition': 'baik',
                  'condition_display': 'Baik',
                  'status': 'tersedia',
                  'status_display': 'Tersedia',
                  'is_available': true,
                  'image_url': null,
                  'owner_username': 'della',
                },
              ],
              'history': [],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TokenStore>.value(value: fakeTokens),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ],
          child: MaterialApp(
            home: SearchScreen(
              title: 'Search',
              icon: Icons.search,
              service: service,
              onLoginTap: () => loginTapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hanya 1 kali request, tidak retry terus-terusan
      expect(searchCalls, 1);
      expect(fakeTokens.clearCalled, isTrue);
      expect(fakeTokens.hasToken, isFalse);
      expect(authProvider.isLoggedIn, isFalse);
      expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
      expect(find.text('Masuk / Daftar'), findsOneWidget);

      await tester.tap(find.text('Masuk / Daftar'));
      await tester.pump();
      expect(loginTapped, isTrue);

      // Pengguna juga bisa memilih lanjut sebagai tamu tanpa token lama
      await tester.tap(find.text('Lanjut tanpa login'));
      await tester.pumpAndSettle();
      expect(searchCalls, 2);
      expect(find.text('Tenda Dome 4P'), findsOneWidget);
    });

    testWidgets(
        'respons 401 saat hapus semua riwayat menampilkan SnackBar sesi habis tanpa retry',
        (tester) async {
      var clearCalls = 0;
      var loginTapped = false;
      final fakeTokens = _FakeTokenStore('expired-token');

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/search/locations/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'locations': ['Depok'],
              'user_city': 'Depok',
              'categories': [
                {'code': 'game', 'label': 'Game'},
              ],
              'conditions': [
                {'code': 'baik', 'label': 'Baik'},
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/search/') {
          return http.Response(
            jsonEncode({
              'status': true,
              'count': 0,
              'user_city': 'Depok',
              'items': [],
              'history': [
                {'id': 1, 'keyword': 'kamera'},
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/search/history/clear/') {
          clearCalls++;
          return http.Response(
            jsonEncode({'status': false, 'message': 'Unauthorized'}),
            401,
          );
        }
        return http.Response('{}', 404);
      });

      final service = SearchService(
        baseUrl: 'http://localhost:8000',
        httpClient: mockClient,
      );

      await tester.pumpWidget(
        Provider<TokenStore>.value(
          value: fakeTokens,
          child: MaterialApp(
            home: SearchScreen(
              title: 'Search',
              icon: Icons.search,
              service: service,
              onLoginTap: () => loginTapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('kamera'), findsOneWidget);
      await tester.tap(find.text('Hapus Semua'));
      await tester.pumpAndSettle();

      expect(clearCalls, 1);
      expect(fakeTokens.clearCalled, isTrue);
      expect(find.text('kamera'), findsNothing);
      expect(find.text('Sesi berakhir. Silakan masuk lagi.'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);

      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(loginTapped, isTrue);
    });
  });
}
