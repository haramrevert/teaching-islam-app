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
    // The few that are drawn show more than one kind.
    final shahada = web[(WebKind.topic, 'foundations.core-beliefs.1')]!;
    expect(
      {for (final l in shahada.links.take(WebLayout.most)) l.to.$1}.length,
      greaterThan(1),
    );
  });

  test('names around the middle never cover each other', () {
    for (final width in [320.0, 360.0, 412.0, 800.0]) {
      for (var n = 1; n <= WebLayout.most; n++) {
        final layout = WebLayout(Size(width, 430), n);
        Rect box(Offset at, double r, double w, double line) => Rect.fromLTRB(
          at.dx - w / 2,
          at.dy - r,
          at.dx + w / 2,
          at.dy + r + 4 + WebLayout.nameLines * line,
        );
        final boxes = [
          box(
            layout.middle,
            WebLayout.middleRadius,
            layout.widthOf(main: true),
            17.1,
          ),
          for (final at in layout.around)
            box(at, WebLayout.radius, layout.nameWidth, 15.3),
        ];
        for (final (i, a) in boxes.indexed) {
          expect(a.left, greaterThanOrEqualTo(0));
          expect(a.right, lessThanOrEqualTo(width));
          expect(a.top, greaterThanOrEqualTo(0));
          expect(a.bottom, lessThanOrEqualTo(430), reason: '$width $n');
          for (final b in boxes.skip(i + 1)) {
            expect(a.overlaps(b), isFalse, reason: '$width wide, $n around');
          }
        }
      }
    }
  });
}
