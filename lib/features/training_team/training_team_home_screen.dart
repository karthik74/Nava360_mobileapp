import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'training_team_models.dart';
import 'training_team_providers.dart';
import 'training_team_ui.dart';

/// Training Team — learner home: announcements, stats, shortcuts, continue
/// watching and recent activity.
class TrainingTeamHomeScreen extends ConsumerWidget {
  const TrainingTeamHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ttHomeProvider);
    final home = async.valueOrNull;
    final s = home?.stats;

    return Scaffold(
      appBar: AppBar(title: const Text('Training Team')),
      body: ProPage(
        onRefresh: () async => ref.invalidate(ttHomeProvider),
        hero: ProHero(
          title: 'Training Team',
          subtitle: 'Learning by the Training Team',
          children: [
            ProHeroStats(stats: [
              ProStat(
                label: 'Videos watched',
                value: s == null ? '—' : '${s.videosCompleted}',
                sub: s == null ? null : '${s.contentsSeen} contents seen',
                dot: AppColors.live,
              ),
              ProStat(
                label: 'Tests passed',
                value: s == null ? '—' : '${s.testsPassed}',
                sub: s == null ? null : 'Avg ${ttPercent(s.avgScore)}',
                dot: const Color(0xFF4CC3DB),
              ),
              ProStat(
                label: 'Attendance',
                value: s == null ? '—' : '${s.attendanceCount}',
                sub: s == null ? null : 'entries',
                dot: const Color(0xFFF2B347),
              ),
            ]),
          ],
        ),
        children: [
          ...async.when<List<Widget>>(
            loading: () => const [AppLoadingBlock(height: 120)],
            error: (e, _) => [
              AppErrorPanel(message: e.toString(), onRetry: () => ref.invalidate(ttHomeProvider)),
            ],
            data: (h) => [
              if (h.homeAnnouncement != null) _AnnouncementCard(ann: h.homeAnnouncement!),
              if (h.activityAnnouncement != null)
                _AnnouncementCard(ann: h.activityAnnouncement!, activity: true),
            ],
          ),
          const _Shortcuts(),
          if (home != null && home.continueWatching.isNotEmpty) ...[
            const ProSectionHeader(title: 'Continue learning', small: true),
            ProListGroup(children: [
              for (final c in home.continueWatching)
                TtContentRow(
                  card: c,
                  onTap: () => context.push('/training-team/content/${c.id}'),
                ),
            ]),
          ],
          if (home != null && home.recent.isNotEmpty) ...[
            const ProSectionHeader(title: 'Recent activity', small: true),
            ProListGroup(children: [
              for (final r in home.recent) _RecentRow(item: r),
            ]),
          ],
          if (home != null && home.continueWatching.isEmpty && home.recent.isEmpty)
            const ProEmpty(
              icon: Icons.school_outlined,
              title: 'Start learning',
              message: 'Open the Knowledge Hub to watch videos and read contents, '
                  'or take a test in the Certification Program.',
            ),
        ],
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, Color, String, String, String)>[
      (Icons.auto_stories_rounded, AppColors.primary, 'Knowledge Hub', 'Videos & contents', '/training-team/hub'),
      (Icons.workspace_premium_rounded, AppColors.accent, 'Certification Program', 'Tests & results', '/training-team/tests'),
      (Icons.how_to_reg_rounded, AppColors.success, 'Attendance', 'Training & meetings', '/training-team/attendance'),
      (Icons.card_membership_rounded, AppColors.pink, 'Certificates', 'Download your PDFs', '/training-team/certificates'),
    ];
    return GridView.count(
      padding: EdgeInsets.zero,
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.16,
      children: [
        for (final it in items)
          ProMenuTile(
            icon: it.$1,
            color: it.$2,
            title: it.$3,
            subtitle: it.$4,
            onTap: () => context.push(it.$5),
          ),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.ann, this.activity = false});
  final TtAnnouncement ann;
  final bool activity;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(activity ? Icons.event_note_rounded : Icons.campaign_rounded,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(activity ? 'Activity' : 'Announcement',
                  style: TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const Spacer(),
              if (ann.updatedAt != null) Text(ttDate(ann.updatedAt), style: AppText.caption),
            ],
          ),
          if (ann.message.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(ann.message,
                style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink)),
          ],
          if (ann.images.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ann.images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) => GestureDetector(
                  onTap: () => _openImage(ctx, ann.images[i]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: ann.images.length == 1 ? 280 : 200,
                      child: ttNetworkImage(ann.images[i], height: 150),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openImage(BuildContext context, TtFileRef f) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(f.name, style: const TextStyle(color: Colors.white)),
        ),
        body: InteractiveViewer(
          maxScale: 5,
          child: Center(child: ttNetworkImage(f, fit: BoxFit.contain)),
        ),
      ),
    ));
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.item});
  final TtRecentItem item;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (item.type) {
      'TEST' => (Icons.quiz_rounded, AppColors.accent),
      'ATTENDANCE' => (Icons.how_to_reg_rounded, AppColors.success),
      _ => (Icons.play_circle_rounded, AppColors.primary),
    };
    return ProListRow(
      leading: ProIconWell(icon: icon, color: color),
      title: item.title,
      subtitle: [if (item.detail != null) item.detail!, ttDateTime(item.at)].join(' · '),
      chevron: false,
    );
  }
}
