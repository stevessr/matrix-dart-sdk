// SPDX-FileCopyrightText: 2025 Famedly GmbH
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:matrix/matrix.dart';
import 'package:test/test.dart';

import 'fake_database.dart';

void main() async {
  final client = Client(
    'testclient',
    httpClient: FakeMatrixApi(),
    database: await getDatabase(),
  );

  group('Bundled relations', () {
    Logs().level = Level.error;

    final room = Room(id: RoomId('!1234'), client: client);

    final bundledEditJson = <String, Object?>{
      'event_id': '\$edit1',
      'sender': '@alice:example.org',
      'origin_server_ts': 2000,
      'type': 'm.room.message',
      'content': {
        'body': '* edited',
        'msgtype': 'm.text',
        'm.new_content': {'body': 'edited', 'msgtype': 'm.text'},
        'm.relates_to': {
          'event_id': '\$source',
          'rel_type': RelationshipTypes.edit,
        },
      },
    };

    Map<String, Object?> sourceEventJson(Map<String, Object?> relations) => {
      'event_id': '\$source',
      'sender': '@alice:example.org',
      'origin_server_ts': 1000,
      'type': 'm.room.message',
      'room_id': room.id,
      'content': {'body': 'original', 'msgtype': 'm.text'},
      'unsigned': {'m.relations': relations},
    };

    tearDownAll(() async => client.dispose());

    test('RoomTimeline ingests a bundled m.replace edit', () {
      final timeline = RoomTimeline(
        room: room,
        chunk: TimelineChunk(
          events: [
            Event.fromJson(
              sourceEventJson({'m.replace': bundledEditJson}),
              room,
            ),
          ],
        ),
      );
      final sourceEvent = timeline.events.single;
      expect(
        timeline
            .aggregatedEvents['\$source']?[RelationshipTypes.edit]
            ?.single
            .eventId,
        '\$edit1',
      );
      expect(sourceEvent.getDisplayEvent(timeline).body, 'edited');
      timeline.cancelSubscriptions();
    });

    test('RoomTimeline ingests a bundled m.annotation chunk', () {
      final reactionJson = <String, Object?>{
        'event_id': '\$reaction1',
        'sender': '@bob:example.org',
        'origin_server_ts': 2000,
        'type': 'm.reaction',
        'content': {
          'm.relates_to': {
            'event_id': '\$source',
            'rel_type': RelationshipTypes.reaction,
            'key': '+1',
          },
        },
      };
      final timeline = RoomTimeline(
        room: room,
        chunk: TimelineChunk(
          events: [
            Event.fromJson(
              sourceEventJson({
                'm.annotation': {
                  'chunk': [reactionJson],
                  'count': 1,
                },
              }),
              room,
            ),
          ],
        ),
      );
      expect(
        timeline
            .aggregatedEvents['\$source']?[RelationshipTypes.reaction]
            ?.single
            .eventId,
        '\$reaction1',
      );
      timeline.cancelSubscriptions();
    });

    test('RoomTimeline survives malformed bundled relations', () {
      final timeline = RoomTimeline(
        room: room,
        chunk: TimelineChunk(
          events: [
            Event.fromJson(
              sourceEventJson({
                'm.replace': {'type': 'm.room.message'},
                'm.annotation': 42,
              }),
              room,
            ),
          ],
        ),
      );
      expect(timeline.aggregatedEvents, isEmpty);
      timeline.cancelSubscriptions();
    });

    test('ThreadTimeline ingests bundled edit and skips bundled thread', () {
      final sourceEvent = Event.fromJson(
        sourceEventJson({
          'm.replace': bundledEditJson,
          'm.thread': {
            'chunk': [
              {
                'event_id': '\$reply1',
                'sender': '@bob:example.org',
                'origin_server_ts': 3000,
                'type': 'm.room.message',
                'content': {
                  'body': 'thread reply',
                  'msgtype': 'm.text',
                  'm.relates_to': {
                    'event_id': '\$source',
                    'rel_type': RelationshipTypes.thread,
                  },
                },
              },
            ],
            'count': 1,
          },
        }),
        room,
      );
      final thread = Thread(
        room: room,
        client: client,
        rootEvent: sourceEvent,
        currentUserParticipated: false,
        count: 1,
        notificationCount: 0,
        highlightCount: 0,
      );
      final timeline = ThreadTimeline(
        thread: thread,
        chunk: TimelineChunk(events: [sourceEvent]),
      );
      expect(
        timeline
            .aggregatedEvents['\$source']?[RelationshipTypes.edit]
            ?.single
            .eventId,
        '\$edit1',
      );
      expect(sourceEvent.getDisplayEvent(timeline).body, 'edited');
      expect(timeline.aggregatedEvents['\$source']?['m.thread'], isNull);
      timeline.cancelSubscriptions();
    });
  });
}
