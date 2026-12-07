import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pinjem_aja_mobile/core/services/api_exception.dart';
import 'package:pinjem_aja_mobile/features/chat/providers/chat_provider.dart';
import 'package:pinjem_aja_mobile/features/chat/services/chat_service.dart';
import 'package:pinjem_aja_mobile/features/chat/widgets/message_composer.dart';

void main() {
  test('starts a general room using the profile user ID', () async {
    final calls = <String>[];
    final service = ChatService(
      () async => {'cookie': 'sessionid=test'},
      baseUrl: 'https://chat.example',
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') {
          expect(request.headers['cookie'], 'sessionid=test');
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
    expect(thread.conversation?.itemName, isNull);
    expect(calls, [
      'POST /api/chat/start/user/17/',
      'GET /api/chat/conversations/28/messages/',
    ]);
  });

  test('retains the existing thread on a failed edit', () async {
    final calls = <String>[];
    final service = ChatService(
      () async => {'cookie': 'sessionid=test'},
      baseUrl: 'https://chat.example',
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        expect(request.headers['cookie'], 'sessionid=test');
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
