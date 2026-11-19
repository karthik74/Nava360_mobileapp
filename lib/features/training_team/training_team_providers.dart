import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'training_team_models.dart';
import 'training_team_repository.dart';

final ttHomeProvider = FutureProvider.autoDispose<TtHome>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).home());

final ttHubProvider = FutureProvider.autoDispose<List<TtHubSection>>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).hub());

/// Content of one hub section, optionally searched server-side.
final ttSectionContentProvider = FutureProvider.autoDispose
    .family<List<TtContentCard>, ({String section, String q})>((ref, key) => ref
        .watch(trainingTeamRepositoryProvider)
        .content(section: key.section, q: key.q));

final ttContentDetailProvider = FutureProvider.autoDispose
    .family<TtContentDetail, int>((ref, id) => ref.watch(trainingTeamRepositoryProvider).contentDetail(id));

final ttTestsProvider = FutureProvider.autoDispose<List<TtTestCard>>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).tests());

final ttAttemptsProvider = FutureProvider.autoDispose<List<TtTestAttempt>>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).myAttempts());

final ttCertificatesProvider = FutureProvider.autoDispose<List<TtCertificate>>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).myCertificates());

final ttAttendanceOptionsProvider = FutureProvider.autoDispose<TtAttendanceOptions>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).attendanceOptions());

final ttMyAttendanceProvider = FutureProvider.autoDispose<List<TtAttendanceRow>>(
    (ref) => ref.watch(trainingTeamRepositoryProvider).myAttendance());

/// Call after anything that changes the learner's progress.
void invalidateTrainingTeamProgress(WidgetRef ref) {
  ref.invalidate(ttHomeProvider);
  ref.invalidate(ttHubProvider);
  ref.invalidate(ttSectionContentProvider);
  ref.invalidate(ttCertificatesProvider);
}
