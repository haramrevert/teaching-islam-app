import 'dart:convert';

import 'package:flutter/services.dart';

/// One open question about something new, with the variants to try. They are listed in
/// assets/content/experiments.json; see docs/EXPERIMENTS.md for how to add one.
class Experiment {
  const Experiment({
    required this.id,
    required this.version,
    required this.title,
    required this.intro,
    required this.low,
    required this.high,
    required this.variants,
    this.preview,
  });

  factory Experiment.fromJson(Map<String, dynamic> j) {
    final scale = (j['scale'] as List).cast<String>();
    return Experiment(
      id: j['id'] as String,
      version: j['version'] as int,
      title: j['title'] as String,
      intro: j['intro'] as String,
      low: scale[0],
      high: scale[1],
      preview: j['preview'] as String?,
      variants: [
        for (final v in (j['variants'] as List).cast<Map<String, dynamic>>())
          Variant(
            id: v['id'] as String,
            title: v['title'] as String,
            description: v['description'] as String?,
            image: v['image'] as String?,
          ),
      ],
    );
  }

  final String id;

  /// Goes up when the variants change, so answers to the old ones are not mixed in.
  final int version;
  final String title;
  final String intro;

  /// What a rating of 1 and of 5 mean.
  final String low;
  final String high;

  /// How a variant is tried: a key of `previews` in previews.dart. Null shows only the
  /// variant's text and picture.
  final String? preview;
  final List<Variant> variants;
}

class Variant {
  const Variant({
    required this.id,
    required this.title,
    this.description,
    this.image,
  });

  final String id;
  final String title;
  final String? description;

  /// An asset to look at, for questions about how something looks.
  final String? image;
}

Future<List<Experiment>> loadExperiments([AssetBundle? bundle]) async {
  final raw = await (bundle ?? rootBundle).loadString(
    'assets/content/experiments.json',
    cache: false,
  );
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return [
    for (final e in (json['experiments'] as List).cast<Map<String, dynamic>>())
      Experiment.fromJson(e),
  ];
}
