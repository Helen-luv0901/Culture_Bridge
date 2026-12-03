import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/models.dart';

abstract class PreferencesRepository {
  bool? get english;
  ShareDraft get draft;
  Future<void> saveLanguage(bool english);
  Future<void> saveDraft(ShareDraft draft);

  /// Posts and official questions the reader has opened; lists show them dimmed.
  Set<String> get readIds;
  Future<void> saveReadIds(Set<String> ids);

  /// Official questions bookmarked on this device (student posts are saved on the server).
  Set<String> get savedFaqs;
  Future<void> saveSavedFaqs(Set<String> ids);

  /// The short "answers come from Google Gemini and can be wrong" notice was shown.
  bool get aiNoticeSeen;
  Future<void> saveAiNoticeSeen();

  /// Procedures the student stamped as done on this device, and when.
  Map<String, DateTime> get stampedProcedures;
  Future<void> saveStampedProcedures(Map<String, DateTime> stamped);

  /// Procedures in progress on this device (我要辦理), oldest first.
  Map<String, ProcedureProgress> get procedureProgress;
  Future<void> saveProcedureProgress(Map<String, ProcedureProgress> progress);
}

class LocalPreferencesRepository implements PreferencesRepository {
  LocalPreferencesRepository(this.preferences);
  final SharedPreferences preferences;

  /// Keeps the read list small; the oldest entries drop off first.
  static const maxReadIds = 500;

  @override
  bool? get english => preferences.getBool('english');
  @override
  ShareDraft get draft {
    try {
      return ShareDraft.fromJson(
        jsonDecode(preferences.getString('draft') ?? '{}')
            as Map<String, dynamic>,
      );
    } on FormatException {
      return const ShareDraft();
    } on TypeError {
      return const ShareDraft();
    }
  }

  @override
  Future<void> saveLanguage(bool english) async {
    await preferences.setBool('english', english);
  }

  @override
  Future<void> saveDraft(ShareDraft draft) async {
    await preferences.setString('draft', jsonEncode(draft.toJson()));
  }

  @override
  Set<String> get readIds => {...?preferences.getStringList('readIds')};
  @override
  Future<void> saveReadIds(Set<String> ids) async {
    final list = ids.toList();
    await preferences.setStringList(
      'readIds',
      list.length > maxReadIds ? list.sublist(list.length - maxReadIds) : list,
    );
  }

  @override
  Set<String> get savedFaqs => {...?preferences.getStringList('savedFaqs')};
  @override
  Future<void> saveSavedFaqs(Set<String> ids) async {
    await preferences.setStringList('savedFaqs', ids.toList());
  }

  @override
  bool get aiNoticeSeen => preferences.getBool('aiNoticeSeen') ?? false;
  @override
  Future<void> saveAiNoticeSeen() async {
    await preferences.setBool('aiNoticeSeen', true);
  }

  /// Stored as "when|id" lines; a line that can't be read is skipped.
  @override
  Map<String, DateTime> get stampedProcedures {
    final out = <String, DateTime>{};
    for (final line in preferences.getStringList('stampedProcedures') ?? []) {
      final cut = line.indexOf('|');
      final when = cut < 0 ? null : DateTime.tryParse(line.substring(0, cut));
      if (when != null && cut + 1 < line.length) {
        out[line.substring(cut + 1)] = when;
      }
    }
    return out;
  }

  @override
  Future<void> saveStampedProcedures(Map<String, DateTime> stamped) async {
    await preferences.setStringList('stampedProcedures', [
      for (final entry in stamped.entries)
        '${entry.value.toIso8601String()}|${entry.key}',
    ]);
  }

  @override
  Map<String, ProcedureProgress> get procedureProgress {
    try {
      final stored = jsonDecode(
        preferences.getString('procedureProgress') ?? '{}',
      ) as Map<String, dynamic>;
      return {
        for (final entry in stored.entries)
          entry.key: ProcedureProgress.fromJson(
            entry.value as Map<String, dynamic>,
          ),
      };
    } on FormatException {
      return {};
    } on TypeError {
      return {};
    }
  }

  @override
  Future<void> saveProcedureProgress(
    Map<String, ProcedureProgress> progress,
  ) async {
    await preferences.setString(
      'procedureProgress',
      jsonEncode({
        for (final entry in progress.entries) entry.key: entry.value.toJson(),
      }),
    );
  }
}
