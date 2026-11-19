import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'training_team_models.dart';
import 'training_team_providers.dart';
import 'training_team_repository.dart';
import 'training_team_ui.dart';

/// The learner's certificates — download (Downloads / Files app) or share the PDF.
class TtCertificatesScreen extends ConsumerWidget {
  const TtCertificatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ttCertificatesProvider);
    final attempts = ref.watch(ttAttemptsProvider);
    final list = async.valueOrNull;

    Future<void> refresh() async {
      ref.invalidate(ttCertificatesProvider);
      ref.invalidate(ttAttemptsProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Certificates')),
      body: ProPage(
        onRefresh: refresh,
        hero: ProHero(
          title: 'My certificates',
          subtitle: list == null
              ? 'Earned from tests and videos'
              : '${list.length} ${list.length == 1 ? 'certificate' : 'certificates'} earned',
        ),
        children: async.when(
          loading: () => const [AppLoadingBlock(height: 72), AppLoadingBlock(height: 72)],
          error: (e, _) => [AppErrorPanel(message: e.toString(), onRetry: refresh)],
          data: (certs) {
            if (certs.isEmpty) {
              return const [
                ProEmpty(
                  icon: Icons.card_membership_outlined,
                  title: 'No certificates yet',
                  message: 'Pass a test in the Certification Program or watch a video to the end to earn one.',
                ),
              ];
            }
            final tests = certs.where((c) => c.isTest).toList();
            final contents = certs.where((c) => !c.isTest).toList();
            final att = attempts.valueOrNull ?? const <TtTestAttempt>[];
            return [
              if (tests.isNotEmpty) ...[
                const ProSectionHeader(title: 'Tests', small: true),
                ProListGroup(children: [
                  for (final c in tests)
                    _CertRow(
                      cert: c,
                      // Attempts still loading: subjectId is used as the attempt id.
                      fetch: () {
                        final a = attemptForCertificate(c, att);
                        return ref
                            .read(trainingTeamRepositoryProvider)
                            .testCertificatePdf(a?.attemptId ?? c.subjectId);
                      },
                    ),
                ]),
              ],
              if (contents.isNotEmpty) ...[
                const ProSectionHeader(title: 'Videos', small: true),
                ProListGroup(children: [
                  for (final c in contents)
                    _CertRow(
                      cert: c,
                      fetch: () => ref
                          .read(trainingTeamRepositoryProvider)
                          .contentCertificatePdf(c.subjectId),
                    ),
                ]),
              ],
            ];
          },
        ),
      ),
    );
  }
}

class _CertRow extends StatelessWidget {
  const _CertRow({required this.cert, required this.fetch});
  final TtCertificate cert;
  final Future<Uint8List> Function() fetch;

  @override
  Widget build(BuildContext context) {
    return ProListRow(
      leading: ProIconWell(
        icon: cert.isTest ? Icons.workspace_premium_rounded : Icons.ondemand_video_rounded,
        color: cert.isTest ? AppColors.success : AppColors.primary,
      ),
      title: cert.title,
      titleMaxLines: 2,
      subtitle: 'Earned ${ttDate(cert.earnedAt)}',
      chevron: false,
      onTap: () => ttHandleCertificate(context, title: cert.title, fetch: fetch),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Download',
            icon: const Icon(Icons.download_rounded),
            onPressed: () => ttHandleCertificate(context, title: cert.title, fetch: fetch),
          ),
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_rounded),
            onPressed: () =>
                ttHandleCertificate(context, title: cert.title, fetch: fetch, share: true),
          ),
        ],
      ),
    );
  }
}
