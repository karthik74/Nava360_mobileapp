import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'training_team_models.dart';
import 'training_team_providers.dart';
import 'training_team_ui.dart';

IconData _sectionIcon(String key) {
  switch (key) {
    case 'MANDATORY_VIDEOS':
      return Icons.ondemand_video_rounded;
    case 'NEW_JOINERS':
      return Icons.waving_hand_rounded;
    case 'NP':
      return Icons.groups_rounded;
    case 'ABOUT_ORGANIZATION':
      return Icons.apartment_rounded;
    case 'BENEFITS':
      return Icons.volunteer_activism_rounded;
    case 'POLICIES':
      return Icons.policy_rounded;
    case 'PRODUCT_KNOWLEDGE':
      return Icons.inventory_2_rounded;
    case 'ROLES_RESPONSIBILITIES':
      return Icons.badge_rounded;
    case 'CIRCULARS':
      return Icons.article_rounded;
    case 'AWARENESS':
      return Icons.lightbulb_rounded;
    case 'JOB_DESCRIPTION':
      return Icons.work_rounded;
    case 'INCENTIVES':
      return Icons.emoji_events_rounded;
    default:
      return Icons.folder_rounded;
  }
}

/// Knowledge Hub — the sections visible to this learner, with progress.
class KnowledgeHubScreen extends ConsumerWidget {
  const KnowledgeHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ttHubProvider);
    final list = async.valueOrNull;
    final total = list?.fold<int>(0, (a, s) => a + s.total) ?? 0;
    final done = list?.fold<int>(0, (a, s) => a + s.completed) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Knowledge Hub')),
      body: ProPage(
        onRefresh: () async => ref.invalidate(ttHubProvider),
        hero: ProHero(
          title: 'Knowledge Hub',
          subtitle: list == null ? 'Videos and contents' : '$done of $total completed',
          children: [
            if (total > 0)
              ProStackBar(parts: [
                MapEntry(done.toDouble(), AppColors.live),
                MapEntry((total - done).toDouble(), Colors.white24),
              ]),
          ],
        ),
        children: async.when(
          loading: () => const [AppLoadingBlock(height: 70), AppLoadingBlock(height: 70)],
          error: (e, _) => [
            AppErrorPanel(message: e.toString(), onRetry: () => ref.invalidate(ttHubProvider)),
          ],
          data: (sections) => sections.isEmpty
              ? const [
                  ProEmpty(
                    icon: Icons.auto_stories_outlined,
                    title: 'Nothing published yet',
                    message: 'Videos and contents from the Training Team will appear here.',
                  ),
                ]
              : [
                  for (final s in sections)
                    ProProgressRow(
                      icon: _sectionIcon(s.section),
                      label: s.label,
                      value: '${s.completed}/${s.total}',
                      progress: s.progress,
                      onTap: () => context.push(
                        '/training-team/hub/${s.section}',
                        extra: s,
                      ),
                    ),
                ],
        ),
      ),
    );
  }
}

/// One hub section: subcategory chips, search and the item list.
class HubSectionScreen extends ConsumerStatefulWidget {
  const HubSectionScreen({super.key, required this.section, this.initial});
  final String section;
  final TtHubSection? initial;

  @override
  ConsumerState<HubSectionScreen> createState() => _HubSectionScreenState();
}

class _HubSectionScreenState extends ConsumerState<HubSectionScreen> {
  final _search = TextEditingController();
  String _q = '';
  int _chip = 0;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final hub = ref.watch(ttHubProvider).valueOrNull;
    final meta = widget.initial ??
        hub?.where((s) => s.section == widget.section).firstOrNull;
    final label = meta?.label ?? widget.section;
    final subs = meta?.subcategories ?? const <TtHubSubcategory>[];
    final key = (section: widget.section, q: _q);
    final async = ref.watch(ttSectionContentProvider(key));

    // Hub subcategory names may be the item's subcategory or (Product
    // Knowledge) its category, so the chip filter matches either.
    final chipLabels = ['All', for (final s in subs) s.name];
    final chip = _chip < chipLabels.length ? _chip : 0;
    bool matches(TtContentCard c) {
      if (chip == 0) return true;
      final name = chipLabels[chip].toLowerCase();
      return (c.subcategory ?? '').toLowerCase() == name ||
          (c.category ?? '').toLowerCase() == name;
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: proLightAppBar(
        context,
        title: label,
        subtitle: meta == null ? null : '${meta.completed} of ${meta.total} completed',
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(ttSectionContentProvider(key)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            ProSearchField(
              controller: _search,
              hint: 'Search $label',
              onChanged: _onSearch,
              onSubmitted: (v) => setState(() => _q = v.trim()),
              onClear: () {
                _search.clear();
                setState(() => _q = '');
              },
            ),
            if (subs.isNotEmpty) ...[
              const SizedBox(height: 12),
              ProChipBar(
                labels: chipLabels,
                counts: [meta?.total ?? 0, for (final s in subs) s.total],
                selected: chip,
                onSelected: (i) => setState(() => _chip = i),
              ),
            ],
            const SizedBox(height: 14),
            ...async.when<List<Widget>>(
              loading: () => const [AppLoadingBlock(height: 72), AppLoadingBlock(height: 72)],
              error: (e, _) => [
                AppErrorPanel(
                  message: e.toString(),
                  onRetry: () => ref.invalidate(ttSectionContentProvider(key)),
                ),
              ],
              data: (items) {
                final shown = items.where(matches).toList();
                if (shown.isEmpty) {
                  return [
                    ProEmpty(
                      icon: Icons.search_off_rounded,
                      title: _q.isEmpty ? 'Nothing here yet' : 'No matches',
                      message: _q.isEmpty
                          ? 'Nothing has been published in this category yet.'
                          : 'Nothing matches “$_q”.',
                    ),
                  ];
                }
                return [
                  ProListGroup(children: [
                    for (final c in shown)
                      TtContentRow(
                        card: c,
                        onTap: () => context.push('/training-team/content/${c.id}'),
                      ),
                  ]),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }
}
