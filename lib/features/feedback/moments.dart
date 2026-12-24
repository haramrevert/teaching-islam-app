/// The few moments that get a sound or a vibration. They are the same ones at which the
/// learner's emblem moves; a failed check has none.
enum Moment {
  topicPassed('topic_passed', 'A topic passed', 150),
  topicRooted('topic_rooted', 'A topic remembered on a later day', 150),
  goalReached('goal_reached', 'Weekly goal reached', 150),
  branchPassed('branch_passed', 'A chapter test passed', 150),
  levelGained('level_gained', 'A new level', 2400),
  treeFinished('tree_finished', 'Every topic of a subject passed', 2400);

  const Moment(this.file, this.title, this.hitMs);

  final String file;
  final String title;

  /// When the main hit falls, in milliseconds after the start. The sounds are made to the
  /// same times (HIT in tool/make_sounds.py).
  final int hitMs;
}

/// What a sound is made of. Each has its own folder in assets/sounds/.
enum SoundSet {
  pen('Pen and paper', 'Pen strokes, and a page laid down', natural: true),
  tile('Tiles', 'Small tiles clicking into place', natural: true),
  water('Water', 'Drops falling into a still basin', natural: true),
  wood('Wooden bars', 'Warm, short notes', natural: false),
  string('Plucked string', 'Soft notes that ring a little', natural: false),
  glass('Glass', 'Clear, light notes', natural: false);

  const SoundSet(this.title, this.description, {required this.natural});

  final String title;
  final String description;

  /// Whether it sounds like a thing, not like a musical instrument.
  final bool natural;

  /// How many versions of each moment there are.
  static const variations = 3;

  String asset(Moment m, int variation) =>
      'assets/sounds/$name/${m.file}_$variation.ogg';
}

/// The basic touches a phone can make. See FeedbackPlayer.kt for how each one is played.
enum Touch { tick, click, thud, rise, fall }

/// One touch in a vibration: when it starts, and how strong it is (0 to 1).
class Beat {
  const Beat(this.atMs, this.touch, this.strength);

  final int atMs;
  final Touch touch;
  final double strength;
}

/// How a vibration feels. Each is built from short separate touches, because a long even
/// buzz feels like an alarm; see docs/sounds-and-vibrations.md.
enum VibrationStyle {
  ripple('Ripple', 'One tap that fades away in small steps'),
  crisp('Crisp', 'A single clear click'),
  heartbeat('Heartbeat', 'Two soft, deep beats'),
  swell('Swell', 'Grows, lands and fades');

  const VibrationStyle(this.title, this.description);

  final String title;
  final String description;

  List<Beat> beats(Moment m) => [
    ...switch (m) {
      Moment.topicPassed => [
        ..._hit(m.hitMs, 0.8),
        const Beat(1400, Touch.tick, 0.5),
      ],
      Moment.topicRooted => _soft(m.hitMs),
      Moment.goalReached => [
        ..._hit(m.hitMs, 0.8),
        const Beat(660, Touch.click, 0.6),
      ],
      Moment.branchPassed => [
        ..._hit(m.hitMs, 1),
        ..._climb(900, 1700),
        const Beat(1900, Touch.click, 0.7),
      ],
      Moment.levelGained => [..._climb(300, 2100), ..._hit(m.hitMs, 1)],
      Moment.treeFinished => [
        ..._climb(300, 2100),
        ..._hit(m.hitMs, 1),
        ..._hit(3850, 0.9),
      ],
    },
  ];

  List<Beat> _hit(int at, double s) => switch (this) {
    ripple => [
      Beat(at, Touch.click, s),
      Beat(at + 90, Touch.tick, s * 0.7),
      Beat(at + 190, Touch.tick, s * 0.5),
      Beat(at + 310, Touch.tick, s * 0.3),
    ],
    crisp => [Beat(at, Touch.click, s)],
    heartbeat => [Beat(at, Touch.thud, s), Beat(at + 330, Touch.thud, s * 0.6)],
    swell => [
      Beat(at - 150, Touch.rise, s * 0.6),
      Beat(at, Touch.click, s),
      Beat(at + 60, Touch.fall, s * 0.6),
    ],
  };

  List<Beat> _soft(int at) => switch (this) {
    ripple => [Beat(at, Touch.tick, 0.7), Beat(at + 110, Touch.tick, 0.4)],
    crisp => [Beat(at, Touch.click, 0.4)],
    heartbeat => [Beat(at, Touch.thud, 0.5)],
    swell => [
      Beat(at - 150, Touch.rise, 0.3),
      Beat(at, Touch.fall, 0.4),
      Beat(at + 150, Touch.tick, 0.3),
    ],
  };

  /// Small steps that get stronger, towards something bigger.
  List<Beat> _climb(int from, int to) {
    final (gap, touch) = switch (this) {
      ripple => (200, Touch.tick),
      crisp => (300, Touch.tick),
      heartbeat => (600, Touch.thud),
      swell => (450, Touch.tick),
    };
    return [
      for (var at = from; at <= to; at += gap)
        Beat(at, touch, 0.2 + 0.4 * (at - from) / (to - from)),
    ];
  }
}
