part of 'bridge_view_model.dart';

mixin _BridgeProcedures on _BridgeCore {
  // ---------- procedures (辦理證件) ----------

  Resource<List<ActionSummary>> actions = const Resource();
  Future<void> loadActions() =>
      _load(() => actions, (r) => actions = r, repository.actions);

  final Map<String, Resource<ActionDetail>> _actions = {};
  Resource<ActionDetail> action(String id) => _actions[id] ?? const Resource();
  Future<void> loadAction(String id) => _load(
    () => action(id),
    (r) => _actions[id] = r,
    () => repository.action(id),
  );

  /// Official questions on the same subject as the procedure [actionId].
  final Map<String, Resource<List<FaqSummary>>> _actionFaqs = {};
  Resource<List<FaqSummary>> actionFaqs(String actionId) =>
      _actionFaqs[actionId] ?? const Resource();
  Future<void> loadActionFaqs(String actionId) => _load(
    () => actionFaqs(actionId),
    (r) => _actionFaqs[actionId] = r,
    () => repository.actionRelatedFaqs(actionId),
  );

  /// Ticked items of a procedure's "what to bring" list (kept while the app is open).
  final Map<String, Set<int>> _documents = {};
  bool documentReady(String actionId, int index) =>
      _documents[actionId]?.contains(index) ?? false;
  int documentsReady(String actionId) => _documents[actionId]?.length ?? 0;
  void toggleDocument(String actionId, int index) {
    final ready = _documents.putIfAbsent(actionId, () => {});
    if (!ready.remove(index)) ready.add(index);
    notifyListeners();
  }

  /// Procedures the student stamped as done, and when; remembered on this device.
  Map<String, DateTime> _stamped = {};
  DateTime? procedureStamped(String actionId) => _stamped[actionId];
  void stampProcedure(String actionId, {DateTime? at}) {
    _stamped[actionId] = at ?? DateTime.now();
    unawaited(preferences.saveStampedProcedures(_stamped));
    notifyListeners();
  }

  void unstampProcedure(String actionId) {
    if (_stamped.remove(actionId) == null) return;
    unawaited(preferences.saveStampedProcedures(_stamped));
    notifyListeners();
  }

  /// Procedures the student is doing (pressed 我要辦理), with the steps ticked so far;
  /// remembered on this device. Home lists them first, the latest on top.
  Map<String, ProcedureProgress> _inProgress = {};
  List<MapEntry<String, ProcedureProgress>> get proceduresInProgress =>
      _inProgress.entries.toList().reversed.toList();
  ProcedureProgress? procedureProgress(String actionId) =>
      _inProgress[actionId];

  void _saveProgress() {
    unawaited(preferences.saveProcedureProgress(_inProgress));
    notifyListeners();
  }

  void startProcedure(
    String actionId, {
    required Text2 title,
    required int steps,
  }) {
    _inProgress[actionId] = ProcedureProgress(
      zh: title.zh,
      en: title.en,
      total: steps,
    );
    _saveProgress();
  }

  void toggleProcedureStep(String actionId, int step) {
    final progress = _inProgress[actionId];
    if (progress == null) return;
    _inProgress[actionId] = progress.toggled(step);
    _saveProgress();
  }

  void cancelProcedure(String actionId) {
    if (_inProgress.remove(actionId) != null) _saveProgress();
  }

  /// Every step is ticked: the procedure leaves Home and gets its stamp.
  void finishProcedure(String actionId) {
    _inProgress.remove(actionId);
    unawaited(preferences.saveProcedureProgress(_inProgress));
    stampProcedure(actionId);
  }
}
