import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'training_team_models.dart';
import 'training_team_providers.dart';
import 'training_team_repository.dart';
import 'training_team_ui.dart';

/// Training Team attendance: Training/Meeting → Online/Offline → form, plus
/// the learner's own attendance history.
class TtAttendanceScreen extends ConsumerStatefulWidget {
  const TtAttendanceScreen({super.key});

  @override
  ConsumerState<TtAttendanceScreen> createState() => _TtAttendanceScreenState();
}

class _TtAttendanceScreenState extends ConsumerState<TtAttendanceScreen> {
  int _tab = 0;
  String? _category; // TRAINING | MEETING
  String? _mode; // ONLINE | OFFLINE

  void _reset() => setState(() {
        _category = null;
        _mode = null;
      });

  @override
  Widget build(BuildContext context) {
    final mine = ref.watch(ttMyAttendanceProvider);
    final count = mine.valueOrNull?.length;
    final inForm = _tab == 0 && _category != null && _mode != null;

    return PopScope(
      canPop: _tab != 0 || _category == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          if (_mode != null) {
            _mode = null;
          } else {
            _category = null;
          }
        });
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Training Attendance')),
        body: ProPage(
          onRefresh: () async => ref.invalidate(ttMyAttendanceProvider),
          hero: ProHero(
            title: 'Attendance',
            subtitle: count == null ? 'Trainings and meetings' : '$count ${count == 1 ? 'entry' : 'entries'} recorded',
            children: [
              ProHeroSegmented(
                labels: const ['Mark attendance', 'My attendance'],
                icons: const [Icons.how_to_reg_rounded, Icons.history_rounded],
                selected: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ],
          ),
          children: _tab == 1
              ? _historyChildren(mine)
              : inForm
                  ? [
                      _AttendanceForm(
                        key: ValueKey('$_category-$_mode'),
                        category: _category!,
                        mode: _mode!,
                        onBack: () => setState(() => _mode = null),
                        onSubmitted: () {
                          ref.invalidate(ttMyAttendanceProvider);
                          ref.invalidate(ttHomeProvider);
                          setState(() {
                            _category = null;
                            _mode = null;
                            _tab = 1;
                          });
                        },
                      ),
                    ]
                  : _chooserChildren(),
        ),
      ),
    );
  }

  List<Widget> _chooserChildren() {
    if (_category == null) {
      return [
        const ProSectionHeader(title: 'What are you attending?', small: true),
        _ChoiceTile(
          icon: Icons.school_rounded,
          color: AppColors.primary,
          title: 'Training',
          subtitle: 'Induction, product, role based, refresher and more',
          onTap: () => setState(() => _category = 'TRAINING'),
        ),
        _ChoiceTile(
          icon: Icons.groups_rounded,
          color: AppColors.accent,
          title: 'Meeting',
          subtitle: 'Regional, review, department and other meetings',
          onTap: () => setState(() => _category = 'MEETING'),
        ),
      ];
    }
    final what = _category == 'MEETING' ? 'meeting' : 'training';
    return [
      ProSectionHeader(
        title: 'How was the $what held?',
        small: true,
        actionLabel: 'Back',
        onAction: _reset,
      ),
      _ChoiceTile(
        icon: Icons.videocam_rounded,
        color: AppColors.info,
        title: 'Online',
        subtitle: 'Video call or webinar',
        onTap: () => setState(() => _mode = 'ONLINE'),
      ),
      _ChoiceTile(
        icon: Icons.location_on_rounded,
        color: AppColors.success,
        title: 'Offline',
        subtitle: 'In person at a venue',
        onTap: () => setState(() => _mode = 'OFFLINE'),
      ),
    ];
  }

  List<Widget> _historyChildren(AsyncValue<List<TtAttendanceRow>> mine) {
    return mine.when(
      loading: () => const [AppLoadingBlock(height: 80), AppLoadingBlock(height: 80)],
      error: (e, _) => [
        AppErrorPanel(message: e.toString(), onRetry: () => ref.invalidate(ttMyAttendanceProvider)),
      ],
      data: (rows) => rows.isEmpty
          ? const [
              ProEmpty(
                icon: Icons.event_available_outlined,
                title: 'No attendance yet',
                message: 'Trainings and meetings you mark will appear here.',
              ),
            ]
          : [
              ProListGroup(children: [
                for (final r in rows)
                  ProListRow(
                    leading: ProIconWell(
                      icon: r.isMeeting ? Icons.groups_rounded : Icons.school_rounded,
                      color: r.isMeeting ? AppColors.accent : AppColors.primary,
                    ),
                    title: r.displayName,
                    titleMaxLines: 2,
                    subtitle: [
                      ttDate(r.trainingDate),
                      if (r.day != null) r.day!,
                      if (r.trainingCode != null) 'Code ${r.trainingCode}',
                      if (r.venue != null) r.venue!,
                    ].join(' · '),
                    meta: [
                      if (r.trainerName1 != null)
                        'Trainer: ${[r.trainerName1, r.trainerName2].whereType<String>().join(', ')}',
                      if (r.markedByName != null) 'Marked by ${r.markedByName}',
                    ].join(' · ').let((s) => s.isEmpty ? null : s),
                    pill: r.mode == 'ONLINE' ? ProPill.info('Online') : ProPill.ok('Offline'),
                    chevron: false,
                  ),
              ]),
            ],
    );
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ProIconWell(icon: icon, color: color, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppText.caption),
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

class _AttendanceForm extends ConsumerStatefulWidget {
  const _AttendanceForm({
    super.key,
    required this.category,
    required this.mode,
    required this.onBack,
    required this.onSubmitted,
  });
  final String category;
  final String mode;
  final VoidCallback onBack;
  final VoidCallback onSubmitted;

  @override
  ConsumerState<_AttendanceForm> createState() => _AttendanceFormState();
}

class _AttendanceFormState extends ConsumerState<_AttendanceForm> {
  late final TtAttendanceDraft _d =
      TtAttendanceDraft(category: widget.category, mode: widget.mode)
        ..trainingDate = DateUtils.dateOnly(DateTime.now());
  final _submissionId = newClientSubmissionId();
  List<String> _problems = const [];
  bool _tried = false;
  bool _busy = false;
  String? _serverError;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _d.trainingDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _d.trainingDate = picked;
        _revalidate();
      });
    }
  }

  void _revalidate([List<String>? dayRequiredFor]) {
    if (_tried) {
      _problems = _d.problems(dayRequiredFor ?? _dayRequiredFor);
    }
  }

  List<String> get _dayRequiredFor =>
      (ref.read(ttAttendanceOptionsProvider).valueOrNull ?? TtAttendanceOptions.fallback)
          .dayRequiredFor;

  Future<void> _submit(TtAttendanceOptions opts) async {
    setState(() {
      _tried = true;
      _serverError = null;
      _problems = _d.problems(opts.dayRequiredFor);
    });
    if (_problems.isNotEmpty) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(trainingTeamRepositoryProvider)
          .markAttendance(_d.toJson(_submissionId, opts.dayRequiredFor));
      messenger.showSnackBar(const SnackBar(content: Text('Attendance submitted ✓')));
      widget.onSubmitted();
    } catch (e) {
      if (!mounted) return;
      setState(() => _serverError = e is ApiException && e.statusCode == 409
          ? 'You have already marked attendance for this ${_d.isMeeting ? 'meeting' : 'training'} on this date.'
          : e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _bad(String fragment) => _problems.any((p) => p.contains(fragment));

  @override
  Widget build(BuildContext context) {
    final optsAsync = ref.watch(ttAttendanceOptionsProvider);
    if (optsAsync.isLoading && !optsAsync.hasValue) {
      return const AppLoadingBlock(height: 240);
    }
    // Fall back to the documented lists if the options call fails.
    final opts = optsAsync.valueOrNull ?? TtAttendanceOptions.fallback;
    final types = _d.isMeeting ? opts.meetingTypes : opts.trainingTypes;
    final what = _d.isMeeting ? 'Meeting' : 'Training';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProSectionHeader(
          title: '$what · ${widget.mode == 'ONLINE' ? 'Online' : 'Offline'}',
          subtitle: '* indicates a required question',
          small: true,
          actionLabel: 'Change',
          onAction: widget.onBack,
        ),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProField(
                label: _d.isMeeting ? 'Type of meeting' : 'Type of training',
                required: true,
                error: _bad('type of') ? 'Required' : null,
                child: DropdownButtonFormField<String>(
                  initialValue: _d.type,
                  isExpanded: true,
                  hint: const Text('Select'),
                  items: [
                    for (final t in types) DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => setState(() {
                    _d.type = v;
                    if (!_d.asksDay(opts.dayRequiredFor)) _d.day = null;
                    _revalidate(opts.dayRequiredFor);
                  }),
                ),
              ),
              if (_d.asksOtherName) ...[
                const SizedBox(height: 12),
                ProField(
                  label: 'Other Meeting Name',
                  required: true,
                  error: _bad('Other Meeting') ? 'Required' : null,
                  child: TextFormField(
                    initialValue: _d.otherMeetingName,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(hintText: 'Enter meeting name'),
                    onChanged: (v) => setState(() {
                      _d.otherMeetingName = v;
                      _revalidate(opts.dayRequiredFor);
                    }),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ProField(
                label: '$what Date',
                required: true,
                error: _bad('Date') ? _problems.firstWhere((p) => p.contains('Date')) : null,
                child: InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                    ),
                    child: Text(_d.trainingDate == null ? 'Select date' : ttDate(_d.trainingDate)),
                  ),
                ),
              ),
              if (!_d.isMeeting) ...[
                const SizedBox(height: 12),
                ProField(
                  label: 'Training Code',
                  required: true,
                  error: _bad('Training Code') ? 'Numbers only, required' : null,
                  child: TextFormField(
                    initialValue: _d.trainingCode,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(20),
                    ],
                    decoration: const InputDecoration(hintText: 'Enter numbers only'),
                    onChanged: (v) => setState(() {
                      _d.trainingCode = v;
                      _revalidate(opts.dayRequiredFor);
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                ProField(
                  label: 'Trainer Name 1',
                  required: true,
                  error: _bad('Trainer Name 1') ? 'Required' : null,
                  child: TextFormField(
                    initialValue: _d.trainerName1,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(hintText: 'Enter trainer name'),
                    onChanged: (v) => setState(() {
                      _d.trainerName1 = v;
                      _revalidate(opts.dayRequiredFor);
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                ProField(
                  label: 'Trainer Name 2',
                  helper: 'Optional',
                  child: TextFormField(
                    initialValue: _d.trainerName2,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(hintText: 'Enter trainer name (optional)'),
                    onChanged: (v) => _d.trainerName2 = v,
                  ),
                ),
                if (_d.asksVenue) ...[
                  const SizedBox(height: 12),
                  ProField(
                    label: 'Training Venue / Place',
                    required: true,
                    error: _bad('Venue') ? 'Required' : null,
                    child: TextFormField(
                      initialValue: _d.venue,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(hintText: 'Your answer'),
                      onChanged: (v) => setState(() {
                        _d.venue = v;
                        _revalidate(opts.dayRequiredFor);
                      }),
                    ),
                  ),
                ],
              ],
              if (_d.asksDay(opts.dayRequiredFor)) ...[
                const SizedBox(height: 12),
                ProField(
                  label: 'Day',
                  required: true,
                  error: _bad('Day is') ? 'Required' : null,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('day-${_d.type}'),
                    initialValue: _d.day,
                    isExpanded: true,
                    hint: const Text('Select'),
                    items: [
                      for (final x in opts.days) DropdownMenuItem(value: x, child: Text(x)),
                    ],
                    onChanged: (v) => setState(() {
                      _d.day = v;
                      _revalidate(opts.dayRequiredFor);
                    }),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_problems.isNotEmpty) ...[
          const SizedBox(height: 12),
          ProNote(
            _problems.length == 1
                ? _problems.first
                : '${_problems.length} questions need attention:\n• ${_problems.join('\n• ')}',
            tone: ProNoteTone.bad,
          ),
        ],
        if (_serverError != null) ...[
          const SizedBox(height: 12),
          ProNote(_serverError!, tone: ProNoteTone.bad),
        ],
        const SizedBox(height: 14),
        FilledButton(
          onPressed: _busy ? null : () => _submit(opts),
          child: Text(_busy ? 'Submitting…' : 'Submit attendance'),
        ),
      ],
    );
  }
}
