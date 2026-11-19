import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import 'training_team_models.dart';
import 'training_team_repository.dart';
import 'training_team_ui.dart';

/// The quiz after a Knowledge Hub item. Pops with the [TtQuizResult] when one
/// was submitted.
class ContentQuizScreen extends ConsumerStatefulWidget {
  const ContentQuizScreen({super.key, required this.card, required this.questions});
  final TtContentCard card;
  final List<TtQuestion> questions;

  @override
  ConsumerState<ContentQuizScreen> createState() => _ContentQuizScreenState();
}

class _ContentQuizScreenState extends ConsumerState<ContentQuizScreen> {
  late List<int?> _answers = List<int?>.filled(widget.questions.length, null);
  bool _submitting = false;
  String? _error;
  TtQuizResult? _result;

  int get _answered => _answers.where((a) => a != null).length;

  Future<void> _submit() async {
    if (_answered < widget.questions.length) {
      setState(() => _error =
          'Answer all ${widget.questions.length} questions before submitting (${widget.questions.length - _answered} left).');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(trainingTeamRepositoryProvider)
          .submitQuiz(widget.card.id, _answers.cast<int>());
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _retake() => setState(() {
        _answers = List<int?>.filled(widget.questions.length, null);
        _result = null;
        _error = null;
      });

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    final r = _result;
    return PopScope(
      // Backing out after a result still hands it to the viewer.
      canPop: r == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _result != null) Navigator.of(context).pop(_result);
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: proLightAppBar(context, title: 'Quiz', subtitle: widget.card.title),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: r != null
              ? [
                  TtResultCard(
                    passed: r.passed,
                    headline: '${r.score} / ${r.total} · ${ttPercent(r.percent)}',
                    lines: [r.passed ? 'Well done — you passed the quiz.' : 'You need 75% to pass.'],
                  ),
                  if (r.review.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const ProSectionHeader(title: 'Review', small: true),
                    const SizedBox(height: 8),
                    for (final (i, q) in qs.indexed) ...[
                      _ReviewCard(
                        number: i + 1,
                        question: q,
                        review: r.review.where((x) => x.questionId == q.id).firstOrNull,
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ]
              : [
                  Text('$_answered of ${qs.length} answered',
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft)),
                  const SizedBox(height: 8),
                  ProBar(value: qs.isEmpty ? 0 : _answered / qs.length),
                  const SizedBox(height: 14),
                  for (final (i, q) in qs.indexed) ...[
                    TtQuestionCard(
                      number: i + 1,
                      total: qs.length,
                      question: q,
                      selected: _answers[i],
                      onSelect: (v) => setState(() => _answers[i] = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_error != null) ProNote(_error!, tone: ProNoteTone.bad),
                ],
        ),
        bottomNavigationBar: ProBottomBar(
          children: [
            if (r == null)
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Submitting…' : 'Submit quiz'),
              )
            else ...[
              if (!r.passed)
                OutlinedButton(onPressed: _retake, child: const Text('Try again')),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(r),
                child: const Text('Done'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.number, required this.question, required this.review});
  final int number;
  final TtQuestion question;
  final TtQuizReview? review;

  @override
  Widget build(BuildContext context) {
    final rv = review;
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
              if (rv != null) rv.isCorrect ? ProPill.ok('Correct') : ProPill.bad('Wrong'),
            ],
          ),
          const SizedBox(height: 6),
          Text(question.question,
              style: const TextStyle(
                  fontSize: 15.5, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.ink)),
          const SizedBox(height: 10),
          for (final (i, o) in question.options.indexed)
            TtOptionTile(
              index: i,
              label: o,
              selected: rv?.selected == i,
              tone: rv == null
                  ? null
                  : i == rv.correct
                      ? true
                      : i == rv.selected
                          ? false
                          : null,
            ),
        ],
      ),
    );
  }
}
