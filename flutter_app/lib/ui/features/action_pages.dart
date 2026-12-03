import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/link.dart';

import '../../domain/api_models.dart';
import '../core/design_system.dart';
import '../core/loading.dart';
import '../view_models/bridge_view_model.dart';
import 'faq_pages.dart';
import 'post_cards.dart';

/// Opens a procedure and remembers it was read.
void openProcedure(BuildContext context, String id) {
  BridgeScope.of(context).markRead('guide:$id');
  context.push('/actions/${Uri.encodeComponent(id)}');
}

/// 辦理證件: every official procedure as one compact card of rows, one of the two pages
/// of the 問答 tab. [folded] keeps the first few with "see all" below them.
class ProcedureSection extends StatefulWidget {
  const ProcedureSection({super.key, this.folded = false});
  final bool folded;
  @override
  State<ProcedureSection> createState() => _ProcedureSectionState();
}

class _ProcedureSectionState extends State<ProcedureSection> {
  /// Rows shown before "see all" when folded.
  static const _folded = 5;
  late bool _all = !widget.folded;

  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return Column(
      key: const Key('procedures-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Only as wide as the words, so the paper beside them is not taken for the text's
        // background.
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              headingLevel: 2,
              child: Text(
                vm.pair('辦理證件', 'Step-by-step procedures'),
                style: displayStyle(22),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              vm.pair(
                '居留證、健保、工作許可、開戶等，從官方公告整理成一步一步的清單。',
                'Residence permit, health insurance, work permit, a bank account and more, '
                    'laid out step by step from official notices.',
              ),
              style: const TextStyle(fontSize: 15, height: 1.7),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ResourceView<List<ActionSummary>>(
          resource: (vm) => vm.actions,
          load: (vm) => vm.loadActions(),
          builder: (context, actions) {
            if (actions.isEmpty) return const SizedBox.shrink();
            final sorted = actions;
            final shown = _all ? sorted : sorted.take(_folded).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProcedureList(actions: shown),
                if (shown.length < sorted.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: OutlinedButton(
                      key: const Key('procedures-more'),
                      onPressed: () => setState(() => _all = true),
                      child: Text(
                        vm.pair(
                          '看全部 ${sorted.length} 項步驟',
                          'See all ${sorted.length} procedures',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Procedures as one card of rows: the title, and how far the reader got.
class ProcedureList extends StatelessWidget {
  const ProcedureList({super.key, required this.actions});
  final List<ActionSummary> actions;
  @override
  // One card per procedure, spaced like the official Q&A list (faint dashed rules were too subtle).
  Widget build(BuildContext context) => CardList(
    gap: 8,
    children: [
      for (final a in actions)
        NoteCard(
          padding: EdgeInsets.zero,
          child: _ProcedureRow(action: a),
        ),
    ],
  );
}

/// One procedure in the same post form as an official question: the title, then a line
/// saying what it is, when it was published and whether it was read.
class _ProcedureRow extends StatelessWidget {
  const _ProcedureRow({required this.action});
  final ActionSummary action;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final read = vm.isRead('guide:${action.id}');
    final stamped = vm.procedureStamped(action.id) != null;
    final meta = [
      vm.pair('辦理證件', 'Procedure'),
      if (action.publishedAt != null) formatDate(action.publishedAt),
      if (read) vm.pair('已看過', 'Read'),
      if (stamped) vm.pair('已辦理', 'Done'),
    ].join(' · ');
    return InkWell(
      key: Key('procedure-row-${action.id}'),
      onTap: () => openProcedure(context, action.id),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title.of(vm.english),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(
                        16,
                        color: read ? Palette.muted : Palette.ink,
                      ).copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 4),
                    Text(meta, style: mutedStyle.copyWith(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (stamped) ...[
                const CheckDot(on: true, size: 24),
                const SizedBox(width: 6),
              ],
              const AppIcon('chevron', size: 18, color: Palette.control),
            ],
          ),
        ),
      ),
    );
  }
}

class ActionDetailPage extends StatelessWidget {
  const ActionDetailPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => ResourceView<ActionDetail>(
    key: ValueKey(id),
    resource: (vm) => vm.action(id),
    load: (vm) => vm.loadAction(id),
    builder: (context, detail) => _ActionDetail(detail: detail),
  );
}

/// Drops "（內政部移民署）" after each sentence: the sources are listed once, under 資料來源.
String withoutCitations(String text, List<SourceInfo> sources) {
  var out = text;
  for (final source in sources) {
    for (final name in {source.publisher, source.publisherEn}) {
      if (name.trim().isEmpty) continue;
      out = out
          .replaceAll('（$name）', '')
          .replaceAll(' ($name)', '')
          .replaceAll('($name)', '');
    }
  }
  return out;
}

class _ActionDetail extends StatefulWidget {
  const _ActionDetail({required this.detail});
  final ActionDetail detail;
  @override
  State<_ActionDetail> createState() => _ActionDetailState();
}

class _ActionDetailState extends State<_ActionDetail> {
  /// Whether the guide was checked by a person, said once beside its sources.
  String _checked(BridgeViewModel vm) {
    final action = widget.detail.summary;
    if (action.verificationStatus == 'verified') {
      final date = formatDate(action.lastVerifiedAt);
      return vm.pair('已驗證 · 最後確認 $date', 'Verified · last checked $date');
    }
    return vm.pair(
      'Culture Bridge 從官方公告整理，還在逐項人工確認；辦理前請以這些來源為準。',
      'Culture Bridge put this together from official notices and is still '
          'checking it line by line; the sources have the final say.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final detail = widget.detail;
    final action = detail.summary;
    vm.markRead('guide:${action.id}');
    final description = withoutCitations(
      action.description.of(vm.english),
      detail.sources,
    );
    return FlowBody(
      maxWidth: 760,
      children: [
        // Only as wide as the words (see ProcedureSection).
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: Palette.ink,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                child: Text(
                  vm.pair('官方', 'Official'),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Palette.onMoss,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                vm.pair('辦理證件 · 從官方公告整理', 'Procedure · From official notices'),
                style: mutedStyle.copyWith(fontSize: 13),
              ),
            ),
          ],
        ),
        PageTitle(action.title.of(vm.english)),
        if (description.isNotEmpty)
          ExpandableText(
            description,
            style: const TextStyle(fontSize: 16, height: 1.75),
          ),
        _KeyFacts(detail: detail),
        if (detail.steps.isNotEmpty)
          _Steps(
            actionId: action.id,
            steps: detail.steps,
            sources: detail.sources,
          ),
        if (detail.documents.isNotEmpty)
          _Documents(actionId: action.id, documents: detail.documents),
        _Finish(
          actionId: action.id,
          title: action.title,
          steps: detail.steps.length,
        ),
        _Sources(sources: detail.sources, checked: _checked(vm)),
        _RelatedFaqs(actionId: action.id),
      ],
    );
  }
}

/// Who it is for, where to go, and how much there is to do, before the details.
class _KeyFacts extends StatelessWidget {
  const _KeyFacts({required this.detail});
  final ActionDetail detail;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final action = detail.summary;
    final size = [
      if (detail.steps.isNotEmpty)
        vm.pair('${detail.steps.length} 個步驟', '${detail.steps.length} steps'),
      if (detail.documents.isNotEmpty)
        vm.pair(
          '要帶 ${detail.documents.length} 份文件',
          '${detail.documents.length} documents to bring',
        ),
    ].join(vm.english ? ' · ' : '・');
    String clean(String text) => withoutCitations(text, detail.sources);
    final facts = [
      if (size.isNotEmpty) (vm.pair('要做的事', 'What it takes'), size),
      if (action.location != null)
        (vm.pair('地點', 'Where'), clean(action.location!.of(vm.english))),
      (vm.t('applicableTo'), clean(action.applicableTo.of(vm.english))),
    ];
    // With large text the labels go above their values instead of being squeezed.
    final stacked = MediaQuery.textScalerOf(context).scale(14) > 18;
    const labelText = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: Palette.muted,
      height: 1.6,
    );
    const valueText = TextStyle(fontSize: 15, height: 1.6);
    return NoteCard(
      key: const Key('guide-key-facts'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(
        children: [
          for (final (i, (label, value)) in facts.indexed) ...[
            if (i > 0) const DashedRule(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: labelText),
                        ExpandableText(value, maxLines: 2, style: valueText),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: vm.english ? 104 : 72,
                          child: Text(label, style: labelText),
                        ),
                        Expanded(
                          child: ExpandableText(
                            value,
                            maxLines: 2,
                            style: valueText,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The official sources, folded away under one line, with how far the guide was checked.
class _Sources extends StatelessWidget {
  const _Sources({required this.sources, required this.checked});
  final List<SourceInfo> sources;
  final String checked;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    // Its own Material: the tile's ink stays with this page, not the shell's Material that
    // the pages above it share.
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('guide-sources'),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: Palette.ink,
          collapsedIconColor: Palette.ink,
          title: Text(
            sources.isEmpty
                ? vm.pair('資料來源（待補上）', 'Sources (to be added)')
                : vm.pair(
                    '資料來源（${sources.length}）',
                    'Sources (${sources.length})',
                  ),
            style: displayStyle(16),
          ),
          subtitle: Text(checked, style: mutedStyle),
          children: [
            for (final source in sources)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SourceLine(source: source),
              ),
          ],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({
    required this.actionId,
    required this.steps,
    required this.sources,
  });
  final String actionId;
  final List<ActionStepInfo> steps;
  final List<SourceInfo> sources;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    // Once the student pressed 我要辦理, each step has a round check to tick.
    final progress = vm.procedureProgress(actionId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          vm.pair('步驟', 'Steps'),
          note: progress == null
              ? null
              : vm.pair(
                  '已完成 ${progress.done.length} / ${steps.length}',
                  '${progress.done.length} of ${steps.length} done',
                ),
        ),
        const SizedBox(height: 10),
        Sheet(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, step) in steps.indexed)
                _StepRow(
                  key: Key('step-$i'),
                  step: step,
                  sources: sources,
                  color: Palette.tint(i),
                  first: i == 0,
                  last: i == steps.length - 1,
                  done: progress?.done.contains(i),
                  onTap: progress == null
                      ? null
                      : () => vm.toggleProcedureStep(actionId, i),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One step on the timeline: a numbered pill joined to the next by a line. [done] is null
/// while the procedure is only being read; otherwise the row ends in a round check and the
/// whole row ticks it.
class _StepRow extends StatelessWidget {
  const _StepRow({
    super.key,
    required this.step,
    required this.sources,
    required this.color,
    required this.first,
    required this.last,
    required this.done,
    required this.onTap,
  });
  final ActionStepInfo step;
  final List<SourceInfo> sources;
  final Color color;
  final bool first;
  final bool last;
  final bool? done;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final ticked = done ?? false;
    final row = Stack(
      children: [
        if (!(first && last))
          Positioned(
            left: 18.5,
            width: 3,
            top: first ? 26 : 0,
            bottom: last ? null : 0,
            height: last ? 26 : null,
            child: const ColoredBox(color: Palette.oat),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ticked ? Palette.muted : color,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
                child: Text(
                  '${step.position}',
                  style: const TextStyle(
                    fontFamily: pixelFont,
                    fontFamilyFallback: [appFont],
                    fontSize: 22,
                    color: Palette.onMoss,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title.of(vm.english),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.5,
                          color: ticked ? Palette.muted : Palette.ink,
                          decoration: ticked
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      if ((step.notesFor(vm.english) ?? '').isNotEmpty)
                        ExpandableText(
                          withoutCitations(step.notesFor(vm.english)!, sources),
                          maxLines: 2,
                          style: mutedStyle.copyWith(fontSize: 14),
                        ),
                      if (step.recentStuckCount > 0)
                        Text(
                          '${step.recentStuckCount} ${vm.t('recentStuck')}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Palette.brickDeep,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (done != null) ...[
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: CheckDot(on: ticked),
                ),
                const SizedBox(width: 2),
              ],
            ],
          ),
        ),
      ],
    );
    if (onTap == null) return row;
    return Semantics(
      checked: ticked,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.control),
        child: row,
      ),
    );
  }
}

/// Doing a procedure: 我要辦理 starts it (it then leads Home as "in progress" and its steps
/// get round checks); 完成辦理 stays grey until every step is ticked, and pressing it marks
/// the procedure done.
class _Finish extends StatelessWidget {
  const _Finish({
    required this.actionId,
    required this.title,
    required this.steps,
  });
  final String actionId;
  final Text2 title;
  final int steps;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final at = vm.procedureStamped(actionId);
    if (at != null) {
      return Sheet(
        key: const Key('procedure-stamped'),
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            const CheckDot(on: true, size: 34),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(vm.pair('已辦理', 'Done'), style: displayStyle(17)),
                  Text(
                    vm.pair(
                      '${formatDate(at)} 完成',
                      'Finished ${formatDate(at)}',
                    ),
                    style: mutedStyle,
                  ),
                ],
              ),
            ),
            TextButton(
              key: const Key('procedure-unstamp'),
              onPressed: () => vm.unstampProcedure(actionId),
              child: Text(vm.pair('取消', 'Undo')),
            ),
          ],
        ),
      );
    }
    final progress = vm.procedureProgress(actionId);
    if (progress == null) {
      return FilledButton(
        key: const Key('start-action'),
        onPressed: () =>
            vm.startProcedure(actionId, title: title, steps: steps),
        child: Text(vm.pair('我要辦理', 'I am doing this')),
      );
    }
    final left = steps - progress.done.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          key: const Key('finish-action'),
          onPressed: left <= 0 ? () => vm.finishProcedure(actionId) : null,
          child: Text(
            left <= 0
                ? vm.pair('完成辦理', 'Finish')
                : vm.pair('完成辦理・還有 $left 個步驟', 'Finish · $left steps to go'),
          ),
        ),
        Center(
          child: TextButton(
            key: const Key('cancel-action'),
            onPressed: () => vm.cancelProcedure(actionId),
            child: Text(vm.pair('取消辦理', 'Stop doing this')),
          ),
        ),
      ],
    );
  }
}

/// The documents to bring, each with a box to tick.
class _Documents extends StatelessWidget {
  const _Documents({required this.actionId, required this.documents});
  final String actionId;
  final List<Text2> documents;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final ready = vm.documentsReady(actionId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          vm.pair('要帶的文件', 'What to bring'),
          note: vm.pair(
            '已備妥 $ready / ${documents.length}',
            '$ready of ${documents.length} ready',
          ),
        ),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            vm.pair('出門前逐項勾一次。', 'Tick each one before you leave.'),
            style: mutedStyle,
          ),
        ),
        const SizedBox(height: 10),
        NoteCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, doc) in documents.indexed) ...[
                if (i > 0) const DashedRule(),
                _DocumentRow(
                  key: Key('document-$i'),
                  label: doc.of(vm.english),
                  ready: vm.documentReady(actionId, i),
                  onTap: () => vm.toggleDocument(actionId, i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    super.key,
    required this.label,
    required this.ready,
    required this.onTap,
  });
  final String label;
  final bool ready;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return Semantics(
      checked: ready,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: ready ? Palette.paleMoss : Palette.high,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: ready ? Palette.moss : Palette.control,
                      width: 1.5,
                    ),
                  ),
                  child: ready
                      ? const Icon(Icons.check, size: 18, color: Palette.moss)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: ready ? Palette.muted : Palette.ink,
                          decoration: ready
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      if (ready)
                        Text(
                          vm.pair('已備妥', 'Ready'),
                          style: mutedStyle.copyWith(fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 相關官方問答: official questions on the same subject; hidden when there are none (or
/// they can't load).
class _RelatedFaqs extends StatelessWidget {
  const _RelatedFaqs({required this.actionId});
  final String actionId;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    if (vm.actionFaqs(actionId).needsLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (vm.actionFaqs(actionId).needsLoad) vm.loadActionFaqs(actionId);
      });
    }
    // FaqList leaves out questions that aren't shown (school administration, no English).
    final faqs = [
      for (final faq in vm.actionFaqs(actionId).data ?? const <FaqSummary>[])
        if (vm.faqShown(faq)) faq,
    ].take(3).toList();
    if (faqs.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('procedure-related-faqs'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(vm.pair('相關官方問答', 'Related official Q&A')),
        const SizedBox(height: 10),
        FaqList(items: faqs),
      ],
    );
  }
}

class SourceLine extends StatelessWidget {
  const SourceLine({super.key, required this.source});
  final SourceInfo source;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          source.title,
          style: const TextStyle(decoration: TextDecoration.underline),
        ),
        // The evidence note is a reviewer's note in Chinese, so English shows the source only.
        Text(
          vm.english
              ? source.publisherFor(true)
              : '${source.publisher} · ${source.evidenceNote}',
          style: const TextStyle(fontSize: 13, color: Palette.muted),
        ),
      ],
    );
    final uri = Uri.tryParse(source.url);
    if (uri == null || !uri.hasScheme) return label;
    return Link(
      uri: uri,
      target: LinkTarget.blank,
      builder: (context, follow) => InkWell(onTap: follow, child: label),
    );
  }
}
