import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/main.dart';
import 'package:teaching_islam/models/content.dart';
import 'package:teaching_islam/state/track.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('content', () {
    test('every lesson listed in sections.json exists and parses', () async {
      final repo = ContentRepository();
      await repo.load();
      expect(repo.sections, hasLength(15));
      for (final s in repo.sections) {
        for (final m in s.modules) {
          for (final id in m.lessonIds) {
            final lesson = await repo.lesson(id);
            expect(lesson.id, id);
            expect(lesson.section, s.id);
            expect(lesson.module, m.id);
            expect(lesson.blocks, isNotEmpty);
          }
        }
      }
    });

    test('no lesson file is left out of sections.json', () {
      final listed = <String>{};
      final raw = jsonDecode(File('assets/content/sections.json').readAsStringSync()) as Map;
      for (final s in raw['sections'] as List) {
        for (final m in (s as Map)['modules'] as List) {
          listed.addAll(((m as Map)['lessons'] as List).cast<String>());
        }
      }
      final files = Directory('assets/content/lessons')
          .listSync()
          .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
          .toSet();
      expect(files.difference(listed), isEmpty);
    });

    test('arabic phrases always have all three lines', () {
      for (final f in Directory('assets/content/lessons').listSync().whereType<File>()) {
        final lesson = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final b in (lesson['blocks'] as List).cast<Map<String, dynamic>>()) {
          final phrase = (b['phrase'] ?? b['text']) as Object?;
          if (phrase is Map) {
            for (final key in ['arabic', 'transliteration', 'translation']) {
              expect(phrase[key], isA<String>(), reason: '${f.path} is missing $key');
            }
          }
        }
      }
    });
  });

  group('track', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('a tied madhab sets its aqeedah', () async {
      final t = Track();
      await t.set(tradition: 'twelver', madhab: 'jafari', aqeedah: null);
      expect(t.aqeedah, 'twelver');
    });

    test('positions from the learner\'s own school rank first', () async {
      final t = Track();
      await t.set(tradition: 'sunni', madhab: 'shafii', aqeedah: 'ashari');
      expect(t.matchScore(const Group(tradition: 'sunni', madhab: 'shafii')),
          greaterThan(t.matchScore(const Group(tradition: 'sunni', madhab: 'hanafi'))));
    });

    test('track-only blocks are hidden from other tracks', () async {
      final t = Track();
      await t.set(tradition: 'sunni');
      expect(t.canSee(const [Group(tradition: 'twelver')]), isFalse);
      await t.set(tradition: 'compare');
      expect(t.canSee(const [Group(tradition: 'twelver')]), isTrue);
    });
  });

  testWidgets('home lists every section and opens the shahada lesson', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final content = ContentRepository();
    final track = Track();
    await tester.runAsync(() async {
      await content.load();
      await track.load();
      await content.lesson('foundations.core-beliefs.1');
    });
    await tester.pumpWidget(TeachingIslamApp(content: content, track: track));

    expect(find.text('Foundations'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Usul al-fiqh'), 200);
    expect(find.text('Usul al-fiqh'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Foundations'), -200);
    await tester.tap(find.text('Foundations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The shahada: the declaration of faith'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ashhadu an lā ilāha'), findsWidgets);
    expect(find.text('Consistency note'), findsNothing);
  });
}
