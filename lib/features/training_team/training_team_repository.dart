import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'training_team_models.dart';

final trainingTeamRepositoryProvider =
    Provider((ref) => TrainingTeamRepository(ref.watch(apiClientProvider)));

/// Learner endpoints of the Training Team module (TT_LEARN_OWN).
class TrainingTeamRepository {
  TrainingTeamRepository(this._api);
  final ApiClient _api;

  static const _base = '/api/training-team';

  static List<T> _list<T>(dynamic d, T Function(Map<String, dynamic>) f) {
    final list = d is List
        ? d
        : (d is Map && d['items'] is List ? d['items'] as List : const []);
    return list.whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList();
  }

  static Map<String, dynamic> _obj(dynamic d) =>
      d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};

  // ── home / hub / content ──

  Future<TtHome> home() =>
      _api.get('$_base/home', parse: (d) => TtHome.fromJson(_obj(d)));

  Future<List<TtHubSection>> hub() =>
      _api.get('$_base/hub', parse: (d) => _list(d, TtHubSection.fromJson));

  Future<List<TtContentCard>> content({
    String? section,
    String? category,
    String? subcategory,
    String? q,
  }) {
    final query = <String, dynamic>{
      if (section != null && section.isNotEmpty) 'section': section,
      if (category != null && category.isNotEmpty) 'category': category,
      if (subcategory != null && subcategory.isNotEmpty) 'subcategory': subcategory,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    };
    return _api.get('$_base/content',
        query: query, parse: (d) => _list(d, TtContentCard.fromJson));
  }

  Future<TtContentDetail> contentDetail(int id) =>
      _api.get('$_base/content/$id', parse: (d) => TtContentDetail.fromJson(_obj(d)));

  /// status = STARTED | COMPLETED.
  Future<TtContentCard> progress(int id, String status) => _api.post(
        '$_base/content/$id/progress',
        body: {'status': status},
        parse: (d) => TtContentCard.fromJson(_obj(d)),
      );

  Future<TtQuizResult> submitQuiz(int id, List<int> answers) => _api.post(
        '$_base/content/$id/quiz',
        body: {'answers': answers},
        parse: (d) => TtQuizResult.fromJson(_obj(d)),
      );

  /// Downloads any FileRef url (signed path or absolute).
  Future<Uint8List> fileBytes(String url) => _api.getBytes(url);

  // ── tests ──

  Future<List<TtTestCard>> tests() =>
      _api.get('$_base/tests', parse: (d) => _list(d, TtTestCard.fromJson));

  Future<TtTestDetail> test(int id) =>
      _api.get('$_base/tests/$id', parse: (d) => TtTestDetail.fromJson(_obj(d)));

  Future<TtTestResult> submitTest(int id, String clientSubmissionId, List<int> answers) =>
      _api.post(
        '$_base/tests/$id/submit',
        body: {'clientSubmissionId': clientSubmissionId, 'answers': answers},
        parse: (d) => TtTestResult.fromJson(_obj(d)),
      );

  Future<List<TtTestAttempt>> myAttempts() => _api.get('$_base/tests/attempts/mine',
      parse: (d) => _list(d, TtTestAttempt.fromJson));

  // ── certificates ──

  Future<List<TtCertificate>> myCertificates() => _api.get('$_base/certificates/mine',
      parse: (d) => _list(d, TtCertificate.fromJson));

  Future<Uint8List> testCertificatePdf(int attemptId) =>
      _api.getBytes('$_base/certificates/test/$attemptId');

  Future<Uint8List> contentCertificatePdf(int contentId) =>
      _api.getBytes('$_base/certificates/content/$contentId');

  // ── attendance ──

  Future<TtAttendanceOptions> attendanceOptions() => _api.get('$_base/attendance/options',
      parse: (d) => TtAttendanceOptions.fromJson(_obj(d)));

  Future<TtAttendanceRow> markAttendance(Map<String, dynamic> body) => _api.post(
        '$_base/attendance',
        body: body,
        parse: (d) => TtAttendanceRow.fromJson(_obj(d)),
      );

  Future<List<TtAttendanceRow>> myAttendance() => _api.get('$_base/attendance/mine',
      parse: (d) => _list(d, TtAttendanceRow.fromJson));
}

/// A random 32-hex-char id for idempotent submissions (tests, attendance).
String newClientSubmissionId() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}
