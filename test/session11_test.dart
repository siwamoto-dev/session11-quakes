import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:session11_quakes/main.dart';

void main() {
  final feed = QuakeFeed.parse(sampleJson);
  group('Filter: deterministic fixture', () {
    test('all preserves order and includes unknown; does not mutate input', () {
      final before = feed.events.map((q) => q.id).toList();
      final all = filterQuakes(feed.events, null);
      expect(all.map((q) => q.id), before);
      expect(all.length, 6);
      expect(all.any((q) => q.mag == null), isTrue);
      expect(identical(all, feed.events), isFalse);
      all.clear();
      expect(feed.events.map((q) => q.id), before);
    });
    test('M5 includes boundary, excludes lower and unknown', () {
      expect(filterQuakes(feed.events, 5.0).map((q) => q.mag), [6.1, 5.2, 5.0]);
    });
    test('M6 gives one event', () {
      expect(filterQuakes(feed.events, 6.0).map((q) => q.mag), [6.1]);
    });
    test('M7 gives zero; empty list is valid', () {
      expect(filterQuakes(feed.events, 7.0), isEmpty);
      expect(filterQuakes([], null), isEmpty);
    });
    test('filter all events before limiting to ten', () {
      final data = [for (var i = 0; i < 11; i++) Quake('new-$i', 4.8, 'sample', 100-i, '{}'),
        const Quake('old-match', 5.0, 'sample', 1, '{}')];
      expect(filterQuakes(data, 5.0).take(10).map((q) => q.id), ['old-match']);
    });
  });
  group('Regression: API contract and parser', () {
    test('parser preserves source count and sorts newest first', () {
      expect(feed.receivedCount, 6);
      expect(feed.events.map((q) => q.id), ['training-F','training-E','training-D','training-C','training-B','training-A']);
      expect(feed.events.last.mag, 4.5);
      expect(feed.events.first.mag, isNull);
      expect(jst(0), '1970-01-01 09:00:00 JST');
    });
    test('GET 200 and UTF-8 body returns feed', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url, Uri.parse(feedUrl));
        return http.Response.bytes(utf8.encode(sampleJson), 200);
      });
      addTearDown(client.close);
      final result = await fetchFeed(client);
      expect(result.events.length, 6);
      expect(result.events.first.place, contains('架空'));
    });
    test('HTTP 503 fails rather than showing zero', () async {
      final client = MockClient((_) async => http.Response('unavailable', 503));
      addTearDown(client.close);
      await expectLater(fetchFeed(client), throwsFormatException);
    });
    test('invalid JSON fails', () async {
      final client = MockClient((_) async => http.Response('not json', 200));
      addTearDown(client.close);
      await expectLater(fetchFeed(client), throwsFormatException);
    });
  });
  testWidgets('Sample UI changes counts, empty message and restores all', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> selectFilter(String label) async {
      final chip = find.widgetWithText(ChoiceChip, label);
      if (!tester.any(chip)) {
        await tester.scrollUntilVisible(chip, -150,
          scrollable: find.descendant(of: find.byType(ListView),
            matching: find.byType(Scrollable)).first);
      }
      expect(chip, findsOneWidget);
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      expect(chip.hitTestable(), findsOneWidget,
          reason: 'Filter chip must be tappable: $label');
      await tester.tap(chip.hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(chip).selected, isTrue,
          reason: 'Filter must be selected: $label');
    }

    Future<void> verifyVisible(Finder target) async {
      final scrollable = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ).first;
      if (!tester.any(target)) {
        await tester.scrollUntilVisible(target, 150, scrollable: scrollable);
      } else {
        await tester.ensureVisible(target);
      }
      await tester.pumpAndSettle();
      expect(target, findsOneWidget);
    }

    await tester.pumpWidget(const Session11App());
    final sample = find.text('模擬データで練習');
    await tester.ensureVisible(sample);
    await tester.tap(sample);
    await tester.pumpAndSettle();
    await verifyVisible(find.textContaining('一致 6件／表示 6件'));

    await selectFilter('M5.0以上');
    await verifyVisible(find.textContaining('一致 3件／表示 3件'));

    await selectFilter('M7.0以上');
    await verifyVisible(find.textContaining('一致 0件／表示 0件'));
    await verifyVisible(find.text('条件に一致する地震は0件です（取得失敗ではありません）'));

    await selectFilter('全件');
    await verifyVisible(find.textContaining('一致 6件／表示 6件'));
    expect(find.textContaining('条件に一致する地震は0件'), findsNothing);
  });
}
