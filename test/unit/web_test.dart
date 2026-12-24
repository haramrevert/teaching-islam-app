import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:teaching_islam/data/content_repository.dart';
import 'package:teaching_islam/features/web/web_index.dart';
import 'package:teaching_islam/features/web/web_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every connection can be followed there and back', () async {
    final content = ContentRepository();
    await content.load();
    final web = WebIndex.of(content);
    expect(WebIndex.of(content), same(web));
    var links = 0;
    for (final item in web.items.values) {
      expect(
        item.links.map((l) => l.to).toSet(),
        hasLength(item.links.length),
        reason: '${item.key} is joined to something twice',
      );
      for (final l in item.links) {
        links++;
        expect(l.words, isNotEmpty);
        expect(
          web[l.to]!.links.where((back) => back.to == item.key),
          hasLength(1),
          reason: '${item.key} - ${l.to}',
        );
      }
    }
    expect(links, greaterThan(1000));

    // Topics are joined as prerequisites.json says, and in no other way.
    for (final item in web.items.values.where((i) => i.kind == WebKind.topic)) {
      expect(
        {
          for (final l in item.links)
            if (l.to.$1 == WebKind.topic) l.to.$2,
        },
        {
          for (final id in [
            ...content.prerequisitesOf(item.id),
            ...content.leadsTo(item.id),
          ])
            if (web[(WebKind.topic, id)] != null) id,
        },
        reason: item.id,
      );
    }
    // The words stand under the listed one's name, so they speak about that one.
    String under(WebKey listed, WebKey middle) =>
        web[middle]!.links.singleWhere((l) => l.to == listed).words;
    for (final l in content.people.links) {
      final (a, b) = ((WebKind.person, l.from), (WebKind.person, l.to));
      expect(under(a, b), l.fromText);
      expect(under(b, a), l.toText);
    }
    const first = (WebKind.topic, 'foundations.core-beliefs.1');
    const next = (WebKind.topic, 'foundations.core-beliefs.2');
    expect(under(first, next), 'Comes before this topic');
    expect(under(next, first), 'Builds on this topic');
    // The few that are drawn show more than one kind.
    final shahada = web[(WebKind.topic, 'foundations.core-beliefs.1')]!;
    expect(
      {for (final l in shahada.links.take(WebLayout.most)) l.to.$1}.length,
      greaterThan(1),
    );
  });

  test('names around the middle never cover each other', () {
    for (final (width, text) in [
      (320.0, 1.0),
      (360.0, 1.0),
      (400.0, 1.25),
      (412.0, 1.0),
      (800.0, 1.0),
      (800.0, 1.25),
    ]) {
      expect(WebLayout.fits(width, text), isTrue);
      for (var n = 1; n <= WebLayout.most; n++) {
        final layout = WebLayout(width, n, textScale: text);
        Rect box(Offset at, double r, double w, double line, int lines) =>
            Rect.fromLTRB(
              at.dx - w / 2,
              at.dy - r,
              at.dx + w / 2,
              at.dy + r + 4 + lines * line * text,
            );
        final boxes = [
          box(
            layout.middle,
            WebLayout.middleRadius,
            layout.widthOf(main: true),
            17.1,
            WebLayout.middleLines,
          ),
          for (final at in layout.around)
            box(
              at,
              WebLayout.radius,
              layout.nameWidth,
              15.3,
              WebLayout.nameLines,
            ),
        ];
        for (final (i, a) in boxes.indexed) {
          expect(a.left, greaterThanOrEqualTo(0));
          expect(a.right, lessThanOrEqualTo(width));
          expect(a.top, greaterThanOrEqualTo(0));
          expect(
            a.bottom,
            lessThanOrEqualTo(layout.size.height),
            reason: '$width $text $n',
          );
          for (final b in boxes.skip(i + 1)) {
            expect(
              a.overlaps(b),
              isFalse,
              reason: '$width wide, text $text, $n around',
            );
          }
        }
      }
    }
  });
}
