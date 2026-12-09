import 'package:pinjem_aja_mobile/features/chat/screens/chat_thread_screen.dart';
import 'package:pinjem_aja_mobile/features/chat/screens/chat_sign_in.dart';
import 'package:pinjem_aja_mobile/features/profile/services/profile_cache.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/chat_item_card.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/message_delete_dialog.dart';
import 'package:pinjem_aja_mobile/features/chat/models/chat_models.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/message_bubble.dart';

import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/core/services/token_store.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/message_composer.dart';
import 'package:pinjem_aja_mobile/features/item/screens/item_detail_screen.dart';
import 'package:pinjem_aja_mobile/features/item/services/item_service.dart';
import 'package:pinjem_aja_mobile/features/profile/providers/auth_provider.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/auth_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/screens/public_profile_screen.dart';
import 'package:pinjem_aja_mobile/features/profile/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({'api_token': 'test-token'});
  });
  testWidgets('expired chat checks auth and opens a single login screen', (
    tester,
  ) async {
    final tokens = TokenStore();
    await tokens.clear();
    final service = _ExpiredAuthService(tokens);
    final auth = AuthProvider(service, cache: _EmptyProfileCache())
      ..user = {'id': 1, 'username': 'demo'}
      ..status = AuthStatus.loggedIn;
    final inbox = ChatInboxProvider(ChatService(tokens))..sessionExpired = true;
    addTearDown(auth.dispose);
    addTearDown(inbox.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<TokenStore>.value(value: tokens),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<ChatInboxProvider>.value(value: inbox),
        ],
        child: const MaterialApp(
          home: ChatSessionListener(child: Scaffold(body: Text('Chat'))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(service.checks, 1);
    expect(auth.status, AuthStatus.loggedOut);
    expect(find.byType(AuthScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AuthScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  test('every chat endpoint uses the token header without a cookie', () async {
    final tokens = TokenStore();
    await tokens.save('chat-access-token');
    final requests = <http.Request>[];
    final service = ChatService(
      tokens,
      client: MockClient((request) async {
        requests.add(request);
        expect(request.headers['Authorization'], 'Token chat-access-token');
        expect(request.headers.containsKey('cookie'), isFalse);
        return _response({
          'conversations': [],
          'messages': [],
          'conversation': {
            'id': 1,
            'other_username': 'pemilik',
            'last_activity_at': '2026-12-08T08:00:00Z',
            'unread_count': 0,
          },
          'chat_message': {
            'id': 2,
            'sender': 1,
            'text': 'Halo',
            'created_at': '2026-12-08T08:00:00Z',
            'deleted_for_everyone': false,
          },
          'message_id': 2,
        });
      }),
    );
    addTearDown(service.close);
    await service.inbox();
    await service.start('item-id');
    await service.startForUser(17);
    await service.messages(1);
    await service.send(1, 'Halo');
    await service.edit(2, 'Halo baru');
    await service.delete(2);
    await service.hide(2);
    expect(requests.length, 8);
  });

  test('401 clears the token and quiet polling stops until sign-in', () async {
    final tokens = TokenStore();
    var requests = 0;
    final inbox = ChatInboxProvider(
      ChatService(
        tokens,
        client: MockClient((_) async {
          requests++;
          return http.Response('', 401);
        }),
      ),
    );
    addTearDown(inbox.dispose);
    await inbox.load();
    expect(inbox.sessionExpired, isTrue);
    expect(tokens.hasToken, isFalse);
    await inbox.load(quiet: true);
    await inbox.load();
    expect(requests, 1);
    expect(inbox.sessionExpired, isTrue);
  });

  test('a late 401 preserves a new account token', () async {
    final tokens = TokenStore();
    await tokens.save('previous-account-token');
    final entered = Completer<void>();
    final response = Completer<http.Response>();
    final service = ChatService(
      tokens,
      client: MockClient((_) async {
        entered.complete();
        return response.future;
      }),
    );
    addTearDown(service.close);
    final pending = service.inbox();
    await entered.future;
    await tokens.save('new-account-token');
    final failure = expectLater(pending, throwsA(isA<ChatSessionExpired>()));
    response.complete(http.Response('', 401));
    await failure;
    expect(tokens.authHeaders['Authorization'], 'Token new-account-token');
  });

  testWidgets(
    'message starts left and footer orders edited, time, and menu on the right',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var deletionRequested = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatMessageBubble(
              message: ChatMessage(
                id: 1,
                senderId: 1,
                text: 'Pesan barang yang sudah diperbarui',
                createdAt: DateTime(2026, 12, 8),
                isDeleted: false,
                editedAt: DateTime(2026, 12, 8, 1),
                contextItem: const ChatItem(
                  id: 'camera',
                  name: 'Kamera dengan nama panjang untuk tes layout',
                  price: 20000,
                ),
              ),
              mine: true,
              onEdit: () {},
              onDelete: () => deletionRequested = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final edited = tester.getRect(find.text('edited'));
      final content = tester.getRect(
        find.text('Pesan barang yang sudah diperbarui'),
      );
      final item = tester.getRect(find.byType(ChatItemCard));
      final timeFinder = find.byWidgetPredicate(
        (widget) => widget is Text && widget.textAlign == TextAlign.right,
      );
      final time = tester.getRect(timeFinder);
      final menu = tester.getRect(find.byTooltip('Opsi pesan'));
      expect(content.left, closeTo(item.left, 0.1));
      expect(
        (tester.widget<Text>(find.text('Pesan barang yang sudah diperbarui')))
            .textAlign,
        TextAlign.left,
      );
      expect(edited.right, lessThan(time.left));
      expect(time.right, lessThanOrEqualTo(menu.left));
      expect(edited.center.dy, closeTo(time.center.dy, 0.1));
      expect(edited.top, greaterThan(content.bottom));
      await tester.tap(find.byTooltip('Opsi pesan'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      expect(find.text('Hapus untuk saya'), findsNothing);
      expect(find.text('Hapus untuk semua'), findsNothing);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(deletionRequested, isTrue);
    },
  );

  testWidgets('received messages have no edit or deletion menu', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMessageBubble(
            message: ChatMessage(
              id: 1,
              senderId: 2,
              text: 'Pesan orang lain',
              createdAt: DateTime(2026, 12, 8),
              isDeleted: false,
            ),
            mine: false,
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      ),
    );
    expect(find.byTooltip('Opsi pesan'), findsNothing);
  });

  testWidgets(
    'delete chooses a scope before confirmation and cancellation keeps the message',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final results = <ChatDeletion?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    results.add(await confirmChatDeletion(context)),
                child: const Text('Mulai hapus'),
              ),
            ),
          ),
        ),
      );
      for (final choice in ['Hapus untuk saya', 'Hapus untuk semua']) {
        await tester.tap(find.text('Mulai hapus'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus pesan?'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(choice));
        await tester.pumpAndSettle();
        expect(find.text('Hapus pesan?'), findsOneWidget);
        expect(
          find.text(
            choice == 'Hapus untuk saya'
                ? 'Pesan ini akan dihapus dari riwayatmu saja.'
                : 'Pesan ini akan dihapus untuk semua peserta.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();
        expect(results.last, isNull);
        await tester.tap(find.text('Mulai hapus'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(choice));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        expect(
          results.last,
          choice == 'Hapus untuk saya'
              ? ChatDeletion.forMe
              : ChatDeletion.forEveryone,
        );
      }
    },
  );

  test(
    'unread badge counts people and filter follows account changes',
    () async {
      final inbox = ChatInboxProvider(
        ChatService(
          TokenStore(),
          client: MockClient(
            (_) async => _response({
              'conversations': [
                for (final row in [
                  (1, 17, 5),
                  (2, 18, 2),
                  (3, 19, 0),
                  (4, 17, 7),
                ])
                  {
                    'id': row.$1,
                    'other_user_id': row.$2,
                    'other_username': 'user${row.$2}',
                    'last_message': 'Halo',
                    'last_activity_at': '2026-12-08T08:00:00Z',
                    'unread_count': row.$3,
                  },
              ],
            }),
          ),
        ),
      );
      addTearDown(inbox.dispose);
      await inbox.load();
      expect(inbox.unreadPeopleCount, 2);
      inbox.filterUnread(true);
      expect(inbox.visibleConversations.length, 3);
      inbox.syncUser(1);
      inbox.syncUser(null);
      await Future<void>.delayed(Duration.zero);
      expect(inbox.unreadPeopleCount, 0);
      expect(inbox.visibleConversations, isEmpty);
    },
  );

  test('item context survives failed send and hide removes only the selected message', () async {
    var failSend = true;
    final thread = ChatThreadProvider(
      ChatService(
        TokenStore(),
        client: MockClient((request) async {
          if (request.url.path.contains('/start/')) {
            return _response({
              'conversation': {
                'id': 8,
                'other_user_id': 17,
                'other_username': 'pemilik',
                'last_activity_at': '2026-12-08T08:00:00Z',
                'unread_count': 0,
                'context_item': {
                  'id': 'camera-id',
                  'name': 'Kamera',
                  'price': 20000,
                },
              },
            });
          }
          if (request.method == 'GET') return _response({'messages': []});
          if (request.url.path.endsWith('/hide/')) {
            return _response({'message_id': 9});
          }
          expect(jsonDecode(request.body)['item_id'], 'camera-id');
          if (failSend) {
            return _response({'message': 'Gagal sementara'}, code: 500);
          }
          return _response({
            'chat_message': {
              'id': 9,
              'sender': 1,
              'text': 'Halo',
              'created_at': '2026-12-08T08:00:00Z',
              'deleted_for_everyone': false,
              'edited_at': '2026-12-08T08:01:00Z',
              'context_item': {
                'id': 'camera-id',
                'name': 'Kamera',
                'price': 20000,
              },
            },
          });
        }),
      ),
      itemId: 'camera-id',
    );
    addTearDown(thread.dispose);
    await thread.load();
    expect(thread.contextItem?.name, 'Kamera');
    await expectLater(thread.send('Halo'), throwsA(isA<ApiException>()));
    expect(thread.contextItem?.name, 'Kamera');
    failSend = false;
    await thread.send('Halo');
    expect(thread.contextItem, isNull);
    expect(thread.messages!.single.editedAt, isNotNull);
    expect(thread.messages!.single.contextItem?.name, 'Kamera');
    await thread.hide(9);
    expect(thread.messages, isEmpty);
  });

  test('distinguishes an expired session from a permission denial', () async {
    final responses = [
      _response({'code': 'not_authenticated'}, code: 403),
      _response({'message': 'Akses ditolak.'}, code: 403),
      _response({'conversations': []}),
    ];
    final tokens = TokenStore();
    final inbox = ChatInboxProvider(
      ChatService(
        tokens,
        baseUrl: 'https://chat.example',
        client: MockClient((_) async => responses.removeAt(0)),
      ),
    );
    addTearDown(inbox.dispose);

    await inbox.load();
    expect(inbox.sessionExpired, isTrue);
    await tokens.save('renewed-token');
    await inbox.load();
    expect(inbox.sessionExpired, isFalse);
    expect(inbox.error, 'Akses ditolak.');
    await inbox.load();
    expect(inbox.conversations, isEmpty);
    expect(inbox.error, isNull);
  });

  test('stops polling after an expired write until a manual reload', () async {
    final requests = <String>[];
    final tokens = TokenStore();
    final thread = ChatThreadProvider(
      ChatService(
        tokens,
        baseUrl: 'https://chat.example',
        client: MockClient((request) async {
          requests.add(request.method);
          if (request.url.path.endsWith('/start/user/17/')) {
            return _response({
              'conversation': {
                'id': 28,
                'other_username': 'pemilik',
                'item_name': null,
                'last_message': null,
                'last_activity_at': '2026-12-07T08:00:00Z',
                'unread_count': 0,
              },
            });
          }
          if (request.method == 'POST') return http.Response('', 401);
          return _response({'messages': []});
        }),
      ),
      targetUserId: 17,
    );
    addTearDown(thread.dispose);

    await thread.load();
    await expectLater(thread.send('Halo'), throwsA(isA<ChatSessionExpired>()));
    expect(thread.messages, isEmpty);
    expect(thread.sessionExpired, isTrue);
    await thread.load(quiet: true);
    expect(requests, ['POST', 'GET', 'POST']);
    await tokens.save('renewed-token');
    await thread.load();
    expect(requests, ['POST', 'GET', 'POST', 'GET']);
    expect(thread.sessionExpired, isFalse);
  });

  testWidgets(
    'opening item chat as a guest requests sign-in before creating a room',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final tokens = TokenStore();
      final auth = AuthProvider(AuthService(tokens))
        ..status = AuthStatus.loggedOut;
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TokenStore>.value(value: tokens),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () =>
                      ChatThreadScreen.openForItem(context, 'item-id'),
                  child: const Text('Buka chat barang'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka chat barang'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.byType(ChatThreadScreen), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(auth.status, AuthStatus.loggedOut);
      expect(find.byType(ChatThreadScreen), findsNothing);
    },
  );

  testWidgets(
    'item detail prompts guests to sign in and links to the owner profile',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final tokens = TokenStore();
      final auth = AuthProvider(AuthService(tokens))
        ..status = AuthStatus.loggedOut;
      addTearDown(auth.dispose);
      final client = MockClient(
        (_) async => _response({
          'item': {
            'id': 'item-id',
            'name': 'Kamera',
            'description': 'Kamera untuk dipinjam',
            'owner_id': 17,
            'owner_username': 'pemilik',
          },
        }),
      );
      addTearDown(client.close);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<TokenStore>.value(value: tokens),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ],
          child: MaterialApp(
            home: ItemDetailScreen(
              itemId: 'item-id',
              service: ItemService(null, httpClient: client),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chat Pemilik'), findsNothing);
      await tester.tap(find.text('Masuk untuk Meminjam'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      final profileButton = find.textContaining('Lihat Profil');
      await tester.ensureVisible(profileButton);
      await tester.tap(profileButton);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) => widget is PublicProfileScreen && widget.userId == 17,
        ),
        findsOneWidget,
      );
    },
  );

  test('starts a general room using the profile user ID', () async {
    final calls = <String>[];
    final service = ChatService(
      TokenStore(),
      baseUrl: 'https://chat.example',
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') {
          expect(request.headers['Authorization'], 'Token test-token');
          expect(request.headers.containsKey('cookie'), isFalse);
          return _response({
            'conversation_id': 28,
            'conversation': {
              'id': 28,
              'other_username': 'pemilik',
              'item_name': null,
              'last_message': null,
              'last_activity_at': '2026-12-07T08:00:00Z',
              'unread_count': 0,
            },
          }, code: 201);
        }
        return _response({'messages': []});
      }),
    );
    final thread = ChatThreadProvider(service, targetUserId: 17);
    addTearDown(thread.dispose);
    await thread.load();
    expect(thread.error, isNull);
    expect(thread.conversation?.id, 28);
    expect(thread.contextItem, isNull);
    expect(calls, [
      'POST /api/chat/start/user/17/',
      'GET /api/chat/conversations/28/messages/',
    ]);
  });

  test('retains the existing thread on a failed edit', () async {
    final calls = <String>[];
    final service = ChatService(
      TokenStore(),
      baseUrl: 'https://chat.example',
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Token test-token');
        expect(request.headers.containsKey('cookie'), isFalse);
        if (request.url.path.endsWith('/start/item-id/')) {
          return _response({
            'conversation': {
              'id': 12,
              'other_username': 'pemilik',
              'item_name': 'Kamera',
              'last_message': null,
              'last_activity_at': '2026-12-07T08:00:00Z',
              'unread_count': 0,
            },
          }, code: 201);
        }
        if (request.method == 'GET') return _response({'messages': []});
        if (request.method == 'PATCH') {
          return _response({
            'errors': {
              'text': ['Isi pesan tidak valid.'],
            },
          }, code: 400);
        }
        final deleted = request.method == 'DELETE';
        if (!deleted) expect(jsonDecode(request.body), {'text': 'Halo 📷'});
        return _response({
          'chat_message': {
            'id': 7,
            'sender': 4,
            'text': deleted ? '' : 'Halo 📷',
            'created_at': '2026-12-07T08:00:00Z',
            'deleted_for_everyone': deleted,
          },
        });
      }),
    );
    final thread = ChatThreadProvider(service, itemId: 'item-id');
    addTearDown(thread.dispose);
    await thread.load();
    expect(thread.conversation?.otherUsername, 'pemilik');
    expect(thread.messages, isEmpty);
    await thread.send('  Halo 📷  ');
    await expectLater(
      thread.edit(7, 'ubah'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Isi pesan tidak valid.',
        ),
      ),
    );
    expect(thread.saving, isFalse);
    expect(thread.messages?.single.text, 'Halo 📷');
    await thread.delete(7);
    expect(thread.messages?.single.isDeleted, isTrue);
    expect(calls, [
      'POST /api/chat/start/item-id/',
      'GET /api/chat/conversations/12/messages/',
      'POST /api/chat/conversations/12/messages/',
      'PATCH /api/chat/messages/7/',
      'DELETE /api/chat/messages/7/',
    ]);
  });

  testWidgets(
    'composer validates and retains a failed draft above a keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      var sends = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Chat')),
            body: Column(
              children: [
                const Expanded(child: SizedBox()),
                MessageComposer(
                  saving: false,
                  onSend: (text) async {
                    sends++;
                    expect(text, 'Halo');
                    return sends == 2;
                  },
                ),
              ],
            ),
          ),
        ),
      );
      final field = find.byType(TextFormField);
      final send = find.byTooltip('Kirim pesan');
      await tester.enterText(field, '   ');
      await tester.tap(send);
      await tester.pump();
      expect(find.text('Tulis pesan terlebih dahulu.'), findsOneWidget);
      expect(sends, 0);
      await tester.enterText(field, 'Halo');
      await tester.tap(send);
      await tester.pump();
      expect(find.text('Halo'), findsOneWidget);
      await tester.tap(send);
      await tester.pump();
      expect(find.text('Halo'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

http.Response _response(Map<String, dynamic> data, {int code = 200}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode({'status': code < 400, ...data})),
      code,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

class _ExpiredAuthService extends AuthService {
  _ExpiredAuthService(super.tokens);
  int checks = 0;
  @override
  Future<Map<String, dynamic>?> status() async {
    checks++;
    return null;
  }
}

class _EmptyProfileCache extends ProfileCache {
  @override
  Future<void> clearAll() async {}
}
