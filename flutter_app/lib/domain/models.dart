import 'package:flutter/foundation.dart';

/// What the student is writing on the Share page. Kept on the device until published.
@immutable
class ShareDraft {
  const ShareDraft({
    this.title = '',
    this.voice = '',
    this.category,
    this.chosenTags = const [],
    this.customTags = const [],
    this.authorDisplay = 'anonymous',
    this.differentFromId,
    this.resumesId,
  });

  final String title;
  final String voice;

  /// One of [postCategories]; null until the student picks one.
  final String? category;

  /// AI-suggested tags the student ticked.
  final List<String> chosenTags;

  /// Tags the student typed in themselves.
  final List<String> customTags;
  final String authorDisplay;

  /// Set when this answers another post ("my experience was different").
  final String? differentFromId;

  /// An unpublished post saved on the server that this draft continues; it is
  /// deleted once the draft is published.
  final String? resumesId;

  bool get isEmpty => title.trim().isEmpty && voice.trim().isEmpty;

  ShareDraft copyWith({
    String? title,
    String? voice,
    String? category,
    List<String>? chosenTags,
    List<String>? customTags,
    String? authorDisplay,
  }) => ShareDraft(
    title: title ?? this.title,
    voice: voice ?? this.voice,
    category: category ?? this.category,
    chosenTags: chosenTags ?? this.chosenTags,
    customTags: customTags ?? this.customTags,
    authorDisplay: authorDisplay ?? this.authorDisplay,
    differentFromId: differentFromId,
    resumesId: resumesId,
  );

  /// The same draft without the link to another post.
  ShareDraft unlinked() => ShareDraft(
    title: title,
    voice: voice,
    category: category,
    chosenTags: chosenTags,
    customTags: customTags,
    authorDisplay: authorDisplay,
    resumesId: resumesId,
  );

  Map<String, Object?> toJson() => {
    'title': title,
    'voice': voice,
    'category': category,
    'chosenTags': chosenTags,
    'customTags': customTags,
    'authorDisplay': authorDisplay,
    'differentFromId': differentFromId,
    'resumesId': resumesId,
  };

  factory ShareDraft.fromJson(Map<String, dynamic> json) => ShareDraft(
    title: json['title'] as String? ?? '',
    voice: json['voice'] as String? ?? '',
    category: json['category'] as String?,
    chosenTags: List<String>.from(json['chosenTags'] as List? ?? const []),
    customTags: List<String>.from(json['customTags'] as List? ?? const []),
    authorDisplay: json['authorDisplay'] as String? ?? 'anonymous',
    differentFromId: json['differentFromId'] as String?,
    resumesId: json['resumesId'] as String?,
  );
}

/// A procedure the student said they are doing (我要辦理), kept on the device: its name in
/// both languages, how many steps it has, and which of them are ticked.
@immutable
class ProcedureProgress {
  const ProcedureProgress({
    required this.zh,
    required this.en,
    required this.total,
    this.done = const {},
  });
  factory ProcedureProgress.fromJson(Map<String, dynamic> json) =>
      ProcedureProgress(
        zh: json['zh'] as String? ?? '',
        en: json['en'] as String? ?? '',
        total: json['total'] as int? ?? 0,
        done: {
          for (final step in json['done'] as List? ?? const [])
            if (step is int) step,
        },
      );
  final String zh;
  final String en;
  final int total;
  final Set<int> done;

  String title(bool english) =>
      (english && en.isNotEmpty) || zh.isEmpty ? en : zh;
  bool get complete => done.length >= total;

  /// The same progress with [step] ticked, or unticked if it was.
  ProcedureProgress toggled(int step) {
    final next = {...done};
    if (!next.remove(step)) next.add(step);
    return ProcedureProgress(zh: zh, en: en, total: total, done: next);
  }

  Map<String, dynamic> toJson() => {
    'zh': zh,
    'en': en,
    'total': total,
    'done': done.toList()..sort(),
  };
}
