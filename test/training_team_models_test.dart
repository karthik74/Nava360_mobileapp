import 'package:flutter_test/flutter_test.dart';
import 'package:nava360/features/training_team/training_team_models.dart';
import 'package:nava360/features/training_team/training_team_repository.dart';

Map<String, dynamic> _file(int id) => {
      'id': id,
      'name': 'f$id.mp4',
      'url': '/api/files/$id?sig=abc',
      'contentType': 'video/mp4',
      'sizeBytes': 1024,
    };

Map<String, dynamic> _card({String status = 'STARTED'}) => {
      'id': 7,
      'section': 'MANDATORY_VIDEOS',
      'category': null,
      'subcategory': 'HR',
      'title': 'About Navachetana',
      'description': 'Intro',
      'language': 'Kannada',
      'kind': 'VIDEO',
      'file': _file(11),
      'thumbnail': null,
      'hasQuiz': true,
      'questionCount': 5,
      'status': status,
      'quizPassed': null,
      'publishedAt': '2026-11-01T10:00:00',
    };

void main() {
  group('TtHome.fromJson', () {
    test('parses announcements, stats, continue watching and recent', () {
      final h = TtHome.fromJson({
        'announcements': {
          'home': {
            'id': 1,
            'kind': 'HOME',
            'message': 'Welcome',
            'images': [_file(3)],
            'updatedAt': '2026-11-18T09:30:00Z',
          },
          'activity': null,
        },
        'stats': {
          'videosCompleted': 4,
          'contentsSeen': 9,
          'testsPassed': 2,
          'attendanceCount': 3,
          'avgScore': 81.5,
        },
        'continueWatching': [_card()],
        'recent': [
          {'type': 'TEST', 'title': 'VL SO Test', 'at': '2026-11-17T12:00:00', 'detail': '80%'},
        ],
      });
      expect(h.homeAnnouncement!.message, 'Welcome');
      expect(h.homeAnnouncement!.images.single.url, '/api/files/3?sig=abc');
      expect(h.activityAnnouncement, isNull);
      expect(h.stats.videosCompleted, 4);
      expect(h.stats.avgScore, 81.5);
      expect(h.continueWatching.single.title, 'About Navachetana');
      expect(h.recent.single.type, 'TEST');
      expect(h.recent.single.detail, '80%');
    });

    test('tolerates an empty body', () {
      final h = TtHome.fromJson({});
      expect(h.homeAnnouncement, isNull);
      expect(h.stats.testsPassed, 0);
      expect(h.stats.avgScore, isNull);
      expect(h.continueWatching, isEmpty);
    });
  });

  group('hub and content', () {
    test('TtHubSection parses subcategories and progress', () {
      final s = TtHubSection.fromJson({
        'section': 'BENEFITS',
        'label': 'Benefits',
        'total': 4,
        'completed': 1,
        'subcategories': [
          {'name': 'ESIC', 'total': 2, 'completed': 1},
          {'name': 'EPF', 'total': 0, 'completed': 0},
        ],
      });
      expect(s.label, 'Benefits');
      expect(s.progress, 0.25);
      expect(s.subcategories.map((e) => e.name), ['ESIC', 'EPF']);
    });

    test('TtContentCard parses the card', () {
      final c = TtContentCard.fromJson(_card());
      expect(c.id, 7);
      expect(c.isVideo, isTrue);
      expect(c.isStarted, isTrue);
      expect(c.file!.id, 11);
      expect(c.thumbnail, isNull);
      expect(c.hasQuiz, isTrue);
      expect(c.questionCount, 5);
      expect(c.quizPassed, isNull);
      expect(c.publishedAt, DateTime(2026, 11, 1, 10));
      expect(c.copyWith(status: 'COMPLETED').isCompleted, isTrue);
    });

    test('TtContentDetail parses key points, sorted chapters and questions', () {
      final d = TtContentDetail.fromJson({
        ..._card(status: 'COMPLETED'),
        'keyPoints': ['One', ' ', 'Two'],
        'chapters': [
          {'title': 'Second', 'at': 90},
          {'title': 'First', 'at': 0},
        ],
        'questions': [
          {'id': 1, 'question': 'Q?', 'options': ['A', 'B', 'C']},
        ],
      });
      expect(d.card.isCompleted, isTrue);
      expect(d.keyPoints, ['One', 'Two']);
      expect(d.chapters.map((c) => c.title), ['First', 'Second']);
      expect(d.questions.single.options, ['A', 'B', 'C']);
    });

    test('key points given as newline text are split', () {
      final d = TtContentDetail.fromJson({..._card(), 'keyPoints': 'a\nb\n'});
      expect(d.keyPoints, ['a', 'b']);
    });

    test('TtQuizResult parses review', () {
      final r = TtQuizResult.fromJson({
        'score': 4,
        'total': 5,
        'percent': 80,
        'passed': true,
        'review': [
          {'questionId': 1, 'selected': 2, 'correct': 2},
          {'questionId': 2, 'selected': 0, 'correct': 1},
        ],
      });
      expect(r.percent, 80.0);
      expect(r.passed, isTrue);
      expect(r.review.first.isCorrect, isTrue);
      expect(r.review.last.isCorrect, isFalse);
    });
  });

  group('tests', () {
    test('TtTestCard parses capped and unlimited tests', () {
      final capped = TtTestCard.fromJson({
        'id': 3,
        'code': 'vl_so_test',
        'title': 'VL SO Test',
        'category': 'VL',
        'questionCount': 50,
        'passPercent': 75,
        'maxAttempts': 3,
        'attemptsUsed': 1,
        'attemptsRemaining': 2,
        'bestPercent': '62.50',
        'passed': false,
        'locked': false,
        'certificateEnabled': true,
        'intro': 'Read carefully',
      });
      expect(capped.maxAttempts, 3);
      expect(capped.bestPercent, 62.5);
      expect(capped.attemptsLabel, '2 of 3 attempts left');

      final open = TtTestCard.fromJson({
        'id': 4,
        'code': 'igl',
        'title': 'IGL',
        'maxAttempts': null,
        'attemptsRemaining': null,
        'attemptsUsed': 0,
      });
      expect(open.maxAttempts, isNull);
      expect(open.passPercent, 75);
      expect(open.attemptsLabel, 'Unlimited attempts');

      final locked = TtTestCard.fromJson({
        'id': 5,
        'title': 'NP',
        'maxAttempts': 1,
        'attemptsUsed': 1,
        'attemptsRemaining': 0,
        'locked': true,
      });
      expect(locked.locked, isTrue);
      expect(locked.attemptsLabel, 'No attempts left');
    });

    test('TtTestDetail carries questions', () {
      final d = TtTestDetail.fromJson({
        'id': 3,
        'title': 'T',
        'questions': [
          {'id': 9, 'question': 'Q', 'options': ['x', 'y']},
        ],
      });
      expect(d.card.id, 3);
      expect(d.questions.single.id, 9);
    });

    test('TtTestResult parses review, or null when hidden', () {
      final r = TtTestResult.fromJson({
        'attemptId': 41,
        'score': 40,
        'total': 50,
        'percent': 80.0,
        'passed': true,
        'attemptsUsed': 2,
        'attemptsRemaining': 1,
        'locked': false,
        'duplicate': false,
        'showScore': true,
        'review': [
          {'questionId': 9, 'question': 'Q', 'selected': 1, 'correct': 0, 'isCorrect': false},
        ],
      });
      expect(r.attemptId, 41);
      expect(r.attemptsRemaining, 1);
      expect(r.review!.single.correct, 0);
      expect(r.review!.single.isCorrect, isFalse);

      final hidden = TtTestResult.fromJson({
        'attemptId': 42,
        'passed': false,
        'showScore': false,
        'review': null,
        'locked': true,
      });
      expect(hidden.review, isNull);
      expect(hidden.showScore, isFalse);
      expect(hidden.locked, isTrue);
    });

    test('TtTestAttempt parses', () {
      final a = TtTestAttempt.fromJson({
        'attemptId': 41,
        'testId': 3,
        'testTitle': 'VL SO Test',
        'score': 40,
        'total': 50,
        'percent': 80,
        'passed': true,
        'completedAt': '2026-11-18T11:00:00',
        'certificateAvailable': true,
      });
      expect(a.testId, 3);
      expect(a.certificateAvailable, isTrue);
      expect(a.completedAt, DateTime(2026, 11, 18, 11));
    });
  });

  group('certificates', () {
    final attempts = [
      TtTestAttempt.fromJson({
        'attemptId': 40, 'testId': 3, 'testTitle': 'T', 'passed': true,
        'certificateAvailable': true, 'completedAt': '2026-11-10T10:00:00',
      }),
      TtTestAttempt.fromJson({
        'attemptId': 41, 'testId': 3, 'testTitle': 'T', 'passed': true,
        'certificateAvailable': true, 'completedAt': '2026-11-18T10:00:00',
      }),
    ];

    test('TtCertificate parses', () {
      final c = TtCertificate.fromJson(
          {'kind': 'CONTENT', 'subjectId': 7, 'title': 'Video', 'earnedAt': '2026-11-01'});
      expect(c.isTest, isFalse);
      expect(c.subjectId, 7);
      expect(c.earnedAt, DateTime(2026, 11, 1));
    });

    test('attemptForCertificate matches attempt id, then latest for test id', () {
      final byAttempt = TtCertificate.fromJson({'kind': 'TEST', 'subjectId': 40, 'title': 'T'});
      expect(attemptForCertificate(byAttempt, attempts)!.attemptId, 40);
      final byTest = TtCertificate.fromJson({'kind': 'TEST', 'subjectId': 3, 'title': 'T'});
      expect(attemptForCertificate(byTest, attempts)!.attemptId, 41);
      final none = TtCertificate.fromJson({'kind': 'TEST', 'subjectId': 99, 'title': 'T'});
      expect(attemptForCertificate(none, attempts), isNull);
    });
  });

  group('attendance', () {
    test('TtAttendanceOptions parses and falls back for empty lists', () {
      final o = TtAttendanceOptions.fromJson({
        'trainingTypes': ['Induction Training'],
        'meetingTypes': [],
        'dayRequiredFor': ['Induction Training'],
        'days': ['Day 1', 'Day 2'],
      });
      expect(o.trainingTypes, ['Induction Training']);
      expect(o.meetingTypes, contains(kOtherMeeting));
      expect(o.days, ['Day 1', 'Day 2']);
    });

    test('TtAttendanceRow parses', () {
      final r = TtAttendanceRow.fromJson({
        'id': 5,
        'employeeId': 12,
        'employeeName': 'Asha',
        'employeeCode': 'E12',
        'branchName': 'Hubli',
        'category': 'MEETING',
        'mode': 'ONLINE',
        'type': kOtherMeeting,
        'trainingName': kOtherMeeting,
        'trainingCode': null,
        'trainingDate': '2026-11-18',
        'otherMeetingName': 'Branch review',
        'day': 'Day 1',
        'markedByName': null,
        'submittedAt': '2026-11-18T15:30:00',
      });
      expect(r.isMeeting, isTrue);
      expect(r.displayName, 'Branch review');
      expect(r.trainingDate, DateTime(2026, 11, 18));
      expect(r.markedByName, isNull);
    });

    const dayFor = ['Induction Training', 'Role Based Training'];
    final now = DateTime(2026, 11, 19, 10);

    test('offline training needs type, code, trainer 1, venue; day only for induction/role based', () {
      final d = TtAttendanceDraft(category: 'TRAINING', mode: 'OFFLINE')
        ..trainingDate = DateTime(2026, 11, 19);
      final p = d.problems(dayFor, now: now);
      expect(p, contains('Select the type of training.'));
      expect(p, contains('Training Code is required.'));
      expect(p, contains('Trainer Name 1 is required.'));
      expect(p, contains('Training Venue / Place is required.'));
      expect(p.any((x) => x.startsWith('Day')), isFalse);

      d
        ..type = 'Induction Training'
        ..trainingCode = '12a'
        ..trainerName1 = 'Ravi'
        ..venue = 'Hubli';
      expect(d.problems(dayFor, now: now),
          ['Training Code must contain numbers only.', 'Day is required.']);

      d
        ..trainingCode = '1234'
        ..day = 'Day 2';
      expect(d.problems(dayFor, now: now), isEmpty);
      final json = d.toJson('sub1', dayFor);
      expect(json['clientSubmissionId'], 'sub1');
      expect(json['trainingDate'], '2026-11-19');
      expect(json['venue'], 'Hubli');
      expect(json['day'], 'Day 2');
      expect(json['trainerName2'], isNull);
    });

    test('online training does not ask for a venue', () {
      final d = TtAttendanceDraft(category: 'TRAINING', mode: 'ONLINE')
        ..type = 'CB Training'
        ..trainingCode = '55'
        ..trainerName1 = 'Ravi'
        ..trainingDate = DateTime(2026, 11, 18);
      expect(d.asksVenue, isFalse);
      expect(d.problems(dayFor, now: now), isEmpty);
      expect(d.toJson('x', dayFor).containsKey('venue'), isFalse);
      expect(d.toJson('x', dayFor).containsKey('day'), isFalse);
    });

    test('training date may not be in the future', () {
      final d = TtAttendanceDraft(category: 'TRAINING', mode: 'ONLINE')
        ..type = 'CB Training'
        ..trainingCode = '55'
        ..trainerName1 = 'Ravi'
        ..trainingDate = DateTime(2026, 11, 20);
      expect(d.problems(dayFor, now: now), ['Training Date cannot be in the future.']);
    });

    test('every meeting needs a day; Other Meeting needs a name; no code or trainer', () {
      final d = TtAttendanceDraft(category: 'MEETING', mode: 'OFFLINE')
        ..type = kOtherMeeting
        ..trainingDate = DateTime(2026, 11, 19);
      expect(d.problems(dayFor, now: now),
          ['Other Meeting Name is required.', 'Day is required.']);
      d
        ..otherMeetingName = 'Branch review'
        ..day = 'Day 1';
      expect(d.problems(dayFor, now: now), isEmpty);
      final json = d.toJson('m1', dayFor);
      expect(json['otherMeetingName'], 'Branch review');
      expect(json.containsKey('trainingCode'), isFalse);
      expect(json.containsKey('trainerName1'), isFalse);
      expect(json.containsKey('venue'), isFalse);
    });
  });

  group('TtWatchTracker', () {
    test('blocks seeking past the furthest watched point before the first full watch', () {
      final t = TtWatchTracker(alreadyWatched: false);
      t.observe(const Duration(seconds: 30), const Duration(seconds: 100), playing: true);
      // Positions seen while paused do not count.
      t.observe(const Duration(seconds: 80), const Duration(seconds: 100), playing: false);
      expect(t.furthest, const Duration(seconds: 30));
      expect(t.clampSeek(const Duration(seconds: 90), const Duration(seconds: 20)),
          const Duration(seconds: 30));
      expect(t.clampSeek(const Duration(seconds: 10), const Duration(seconds: 20)),
          const Duration(seconds: 10));
      expect(t.clampSeek(const Duration(seconds: -5), Duration.zero), Duration.zero);
    });

    test('a real end needs playback through most of the video', () {
      final t = TtWatchTracker(alreadyWatched: false);
      t.observe(const Duration(seconds: 50), const Duration(seconds: 100), playing: true);
      expect(t.isRealEnd(), isFalse);
      t.observe(const Duration(seconds: 99), const Duration(seconds: 100), playing: true);
      expect(t.isRealEnd(), isTrue);
      expect(TtWatchTracker(alreadyWatched: false).isRealEnd(), isFalse);
    });

    test('a watched video seeks freely', () {
      final t = TtWatchTracker(alreadyWatched: true);
      t.observe(Duration.zero, const Duration(seconds: 100), playing: false);
      expect(t.clampSeek(const Duration(seconds: 90), Duration.zero), const Duration(seconds: 90));
    });
  });

  test('newClientSubmissionId is 32 hex chars and unique', () {
    final a = newClientSubmissionId();
    expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(newClientSubmissionId(), isNot(a));
  });
}
