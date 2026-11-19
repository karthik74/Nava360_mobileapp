import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_client.dart';
import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'training_team_models.dart';
import 'training_team_providers.dart';
import 'training_team_repository.dart';
import 'training_team_ui.dart';

/// Certification Program — the tests this learner can take, and their attempts.
class TestsScreen extends ConsumerWidget {
  const TestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ttTestsProvider);
    final attempts = ref.watch(ttAttemptsProvider).valueOrNull ?? const <TtTestAttempt>[];
    final list = async.valueOrNull;
    final passed = list?.where((t) => t.passed).length ?? 0;

    Future<void> refresh() async {
      ref.invalidate(ttTestsProvider);
      ref.invalidate(ttAttemptsProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Certification Program')),
      body: ProPage(
        onRefresh: refresh,
        hero: ProHero(
          title: 'Certification Program',
          subtitle: list == null
              ? 'Tests and certificates'
              : '${list.length} ${list.length == 1 ? 'test' : 'tests'} · $passed passed',
        ),
        children: [
          ...async.when<List<Widget>>(
            loading: () => const [AppLoadingBlock(height: 90), AppLoadingBlock(height: 90)],
            error: (e, _) => [AppErrorPanel(message: e.toString(), onRetry: refresh)],
            data: (tests) => tests.isEmpty
                ? const [
                    ProEmpty(
                      icon: Icons.quiz_outlined,
                      title: 'No tests for you yet',
                      message: 'Tests assigned to your role will appear here.',
                    ),
                  ]
                : [for (final t in tests) _TestCardTile(test: t)],
          ),
          if (attempts.isNotEmpty) ...[
            const ProSectionHeader(title: 'My attempts', small: true),
            ProListGroup(children: [
              for (final a in attempts)
                ProListRow(
                  leading: ProIconWell(
                    icon: a.passed ? Icons.verified_rounded : Icons.history_rounded,
                    color: a.passed ? AppColors.success : AppColors.muted,
                  ),
                  title: a.testTitle,
                  subtitle: '${a.score}/${a.total} · ${ttPercent(a.percent)} · ${ttDateTime(a.completedAt)}',
                  pill: a.passed ? ProPill.ok('Passed') : ProPill.warn('Not passed'),
                  chevron: false,
                  trailing: a.certificateAvailable
                      ? IconButton(
                          tooltip: 'Download certificate',
                          icon: const Icon(Icons.download_rounded),
                          onPressed: () => ttHandleCertificate(
                            context,
                            title: a.testTitle,
                            fetch: () => ref
                                .read(trainingTeamRepositoryProvider)
                                .testCertificatePdf(a.attemptId),
                          ),
                        )
                      : null,
                ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _TestCardTile extends StatelessWidget {
  const _TestCardTile({required this.test});
  final TtTestCard test;

  @override
  Widget build(BuildContext context) {
    final t = test;
    final Widget pill = t.passed
        ? ProPill.ok('Passed')
        : t.locked
            ? ProPill.bad('Locked')
            : t.attemptsUsed > 0
                ? ProPill.warn('Not passed')
                : ProPill.neutral('Not attempted');
    return GlassCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        onTap: () => context.push('/training-team/tests/${t.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ProIconWell(
                icon: t.passed ? Icons.workspace_premium_rounded : Icons.quiz_rounded,
                color: t.passed ? AppColors.success : (t.locked ? AppColors.danger : AppColors.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title,
                        style: const TextStyle(
                            fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    const SizedBox(height: 3),
                    Text(
                      [
                        '${t.questionCount} questions',
                        'Pass ${ttPercent(t.passPercent)}',
                        t.attemptsLabel,
                        if (t.bestPercent != null) 'Best ${ttPercent(t.bestPercent)}',
                      ].join(' · '),
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 8),
                    pill,
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

enum _Stage { intro, taking, result }

/// One test: intro and attempt gate → questions → result and review.
class TestTakeScreen extends ConsumerStatefulWidget {
  const TestTakeScreen({super.key, required this.testId});
  final int testId;

  @override
  ConsumerState<TestTakeScreen> createState() => _TestTakeScreenState();
}

class _TestTakeScreenState extends ConsumerState<TestTakeScreen> {
  TtTestDetail? _detail;
  TtTestCard? _summary; // from the list, for when the detail is refused
  String? _loadError;
  bool _loading = true;

  _Stage _stage = _Stage.intro;
  List<int?> _answers = const [];
  String? _submissionId;
  bool _submitting = false;
  String? _error;
  TtTestResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final repo = ref.read(trainingTeamRepositoryProvider);
    try {
      final d = await repo.test(widget.testId);
      if (!mounted) return;
      setState(() {
        _detail = d;
        _loading = false;
      });
    } catch (e) {
      TtTestCard? summary;
      try {
        summary = (await repo.tests()).where((t) => t.id == widget.testId).firstOrNull;
      } catch (_) {}
      if (!mounted) return;
      final forbidden = e is ApiException && e.statusCode == 403;
      setState(() {
        _summary = summary;
        _loadError = forbidden
            ? (summary?.locked == true
                ? 'All attempts for this test have been used. Speak to your manager.'
                : 'This test is not available to you.')
            : e.toString();
        _loading = false;
      });
    }
  }

  void _start() {
    final qs = _detail?.questions ?? const [];
    setState(() {
      _answers = List<int?>.filled(qs.length, null);
      _submissionId = newClientSubmissionId();
      _result = null;
      _error = null;
      _stage = _Stage.taking;
    });
  }

  int get _answered => _answers.where((a) => a != null).length;

  Future<void> _submit() async {
    final qs = _detail!.questions;
    if (_answered < qs.length) {
      setState(() => _error =
          'Answer all ${qs.length} questions before submitting (${qs.length - _answered} left).');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit test?'),
        content: const Text('This uses one attempt. You cannot change your answers afterwards.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // The same submission id is reused if this has to be retried, so a
      // request that reached the server is never counted twice.
      final r = await ref
          .read(trainingTeamRepositoryProvider)
          .submitTest(widget.testId, _submissionId!, _answers.cast<int>());
      if (!mounted) return;
      setState(() {
        _result = r;
        _stage = _Stage.result;
      });
      ref.invalidate(ttTestsProvider);
      ref.invalidate(ttAttemptsProvider);
      invalidateTrainingTeamProgress(ref);
    } catch (e) {
      if (!mounted) return;
      final locked = e is ApiException && e.statusCode == 409;
      setState(() => _error = locked
          ? 'This test is locked — all attempts have been used.'
          : e.toString());
      if (locked) ref.invalidate(ttTestsProvider);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<bool> _confirmLeave() async {
    if (_stage != _Stage.taking || _answered == 0) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave the test?'),
        content: const Text('Your answers have not been submitted and will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Leave')),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final card = _detail?.card ?? _summary;
    return PopScope(
      canPop: _stage != _Stage.taking || _answered == 0,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: proLightAppBar(
          context,
          title: card?.title ?? 'Test',
          subtitle: _stage == _Stage.taking ? '$_answered of ${_answers.length} answered' : card?.category,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: switch (_stage) {
                  _Stage.intro => _introChildren(),
                  _Stage.taking => _takingChildren(),
                  _Stage.result => _resultChildren(),
                },
              ),
        bottomNavigationBar: _loading ? null : _bottomBar(),
      ),
    );
  }

  Widget? _bottomBar() {
    final d = _detail;
    switch (_stage) {
      case _Stage.intro:
        if (d == null) return null;
        final c = d.card;
        final canStart = !c.locked && d.questions.isNotEmpty;
        return ProBottomBar(children: [
          FilledButton(
            onPressed: canStart ? _start : null,
            child: Text(d.questions.isEmpty
                ? 'No questions published yet'
                : c.locked
                    ? 'Locked'
                    : c.attemptsUsed == 0
                        ? 'Start test'
                        : 'Re-attempt'),
          ),
        ]);
      case _Stage.taking:
        return ProBottomBar(children: [
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Submitting…' : 'Submit test'),
          ),
        ]);
      case _Stage.result:
        final r = _result!;
        return ProBottomBar(children: [
          if (!r.passed && !r.locked && (r.attemptsRemaining == null || r.attemptsRemaining! > 0))
            OutlinedButton(onPressed: _start, child: const Text('Re-attempt')),
          FilledButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('Done')),
        ]);
    }
  }

  List<Widget> _introChildren() {
    final d = _detail;
    if (d == null) {
      return [
        ProNote(_loadError ?? 'This test could not be loaded.', tone: ProNoteTone.bad),
        const SizedBox(height: 12),
        if (_summary == null || _summary!.locked == false)
          OutlinedButton(onPressed: _load, child: const Text('Try again')),
      ];
    }
    final c = d.card;
    return [
      GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.ink)),
            if ((c.intro ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(c.intro!,
                  style: const TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.inkSoft)),
            ],
            const SizedBox(height: 14),
            ProKeyValue(rows: [
              MapEntry('Questions', '${d.questions.length}'),
              MapEntry('Pass mark', ttPercent(c.passPercent)),
              MapEntry('Attempts', c.attemptsLabel),
              if (c.bestPercent != null) MapEntry('Best score', ttPercent(c.bestPercent)),
              MapEntry('Certificate', c.certificateEnabled ? 'On passing' : 'Not issued'),
            ]),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (c.passed)
        const ProNote('You have passed this test. Nothing further is required.',
            tone: ProNoteTone.ok, icon: Icons.verified_rounded)
      else if (c.locked)
        ProNote(
          c.maxAttempts == 1
              ? 'Your one attempt has been used. It did not reach the pass mark.'
              : 'All ${c.maxAttempts ?? ''} attempts have been used. Speak to your manager.',
          tone: ProNoteTone.bad,
          icon: Icons.lock_rounded,
        )
      else if (c.maxAttempts != null)
        ProNote(
          c.attemptsUsed == 0
              ? 'You have ${c.maxAttempts} ${c.maxAttempts == 1 ? 'attempt' : 'attempts'}. Passing needs ${ttPercent(c.passPercent)}.'
              : 'Attempt ${c.attemptsUsed + 1} of ${c.maxAttempts} · ${c.attemptsLabel}.',
          tone: ProNoteTone.info,
        ),
    ];
  }

  List<Widget> _takingChildren() {
    final qs = _detail!.questions;
    return [
      ProBar(value: qs.isEmpty ? 0 : _answered / qs.length),
      const SizedBox(height: 14),
      for (final (i, q) in qs.indexed) ...[
        TtQuestionCard(
          number: i + 1,
          total: qs.length,
          question: q,
          selected: _answers[i],
          onSelect: _submitting ? null : (v) => setState(() => _answers[i] = v),
        ),
        const SizedBox(height: 12),
      ],
      if (_error != null) ProNote(_error!, tone: ProNoteTone.bad),
    ];
  }

  List<Widget> _resultChildren() {
    final r = _result!;
    final c = _detail!.card;
    final qs = {for (final q in _detail!.questions) q.id: q};
    final remaining = r.attemptsRemaining;
    return [
      TtResultCard(
        passed: r.passed,
        headline: r.showScore ? '${r.score} / ${r.total} · ${ttPercent(r.percent)}' : (r.passed ? 'Passed' : 'Not passed'),
        lines: [
          if (r.duplicate) 'This attempt was already recorded.',
          if (r.passed)
            'Congratulations — you passed ${c.title}.'
          else if (r.locked || remaining == 0)
            'No attempts left. Speak to your manager.'
          else if (remaining != null)
            '$remaining ${remaining == 1 ? 'attempt' : 'attempts'} left · pass mark ${ttPercent(c.passPercent)}'
          else
            'Pass mark ${ttPercent(c.passPercent)} — you can try again.',
        ],
      ),
      if (r.passed && c.certificateEnabled) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => ttHandleCertificate(
                  context,
                  title: c.title,
                  fetch: () =>
                      ref.read(trainingTeamRepositoryProvider).testCertificatePdf(r.attemptId),
                ),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Certificate'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => ttHandleCertificate(
                  context,
                  title: c.title,
                  share: true,
                  fetch: () =>
                      ref.read(trainingTeamRepositoryProvider).testCertificatePdf(r.attemptId),
                ),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
      ],
      if (r.review != null && r.review!.isNotEmpty) ...[
        const SizedBox(height: 16),
        ProSectionHeader(
          title: 'Review',
          subtitle: '${r.review!.where((x) => x.isCorrect).length} of ${r.review!.length} correct',
          small: true,
        ),
        const SizedBox(height: 8),
        for (final (i, rv) in r.review!.indexed) ...[
          _TestReviewCard(number: i + 1, review: rv, question: qs[rv.questionId]),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }
}

class _TestReviewCard extends StatelessWidget {
  const _TestReviewCard({required this.number, required this.review, this.question});
  final int number;
  final TtTestReview review;
  final TtQuestion? question;

  @override
  Widget build(BuildContext context) {
    final options = question?.options ?? const <String>[];
    final text = review.question.isNotEmpty ? review.question : (question?.question ?? '');
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Question $number',
                    style: TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary)),
              ),
              review.isCorrect ? ProPill.ok('Correct') : ProPill.bad('Wrong'),
            ],
          ),
          const SizedBox(height: 6),
          Text(text,
              style: const TextStyle(
                  fontSize: 15.5, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 10),
          if (options.isEmpty)
            Text(
              [
                'Your answer: ${review.selected == null ? '—' : String.fromCharCode(65 + review.selected!)}',
                if (review.correct != null) 'Correct: ${String.fromCharCode(65 + review.correct!)}',
              ].join(' · '),
              style: AppText.caption,
            )
          else
            for (final (i, o) in options.indexed)
              TtOptionTile(
                index: i,
                label: o,
                selected: review.selected == i,
                tone: i == review.correct
                    ? true
                    : (i == review.selected && !review.isCorrect)
                        ? false
                        : null,
              ),
        ],
      ),
    );
  }
}
