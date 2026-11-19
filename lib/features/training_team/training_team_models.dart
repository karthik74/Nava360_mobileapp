// Models for the learner side of the Training Team module
// (`/api/training-team/...`, permission TT_LEARN_OWN). Shapes follow
// Training_Team_Design.md section 5; every parser is lenient (missing fields
// fall back to empty values) because the backend is written in parallel.

int _int(dynamic v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt() ?? fallback;
  return fallback;
}

int? _intOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt();
  return null;
}

double _double(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

double? _doubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

String _str(dynamic v, [String fallback = '']) => v == null ? fallback : v.toString();

String? _strOrNull(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

bool _bool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() == 'true';
  if (v is num) return v != 0;
  return fallback;
}

bool? _boolOrNull(dynamic v) => v == null ? null : _bool(v);

DateTime? _date(dynamic v) {
  if (v == null) return null;
  if (v is List && v.length >= 3) {
    // Jackson array dates: [yyyy, m, d, (h, min, s)]
    final p = v.map((e) => _int(e)).toList();
    return DateTime(p[0], p[1], p[2], p.length > 3 ? p[3] : 0, p.length > 4 ? p[4] : 0,
        p.length > 5 ? p[5] : 0);
  }
  return DateTime.tryParse(v.toString());
}

List<Map<String, dynamic>> _maps(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

List<String> _strings(dynamic v) =>
    v is List ? v.where((e) => e != null).map((e) => e.toString()).toList() : const [];

Map<String, dynamic>? _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : null;

// ───────────────────────────── shared ─────────────────────────────

/// `FileRef = {id, name, url, contentType, sizeBytes}`; url is a signed path.
class TtFileRef {
  const TtFileRef({
    required this.id,
    required this.name,
    required this.url,
    this.contentType,
    this.sizeBytes,
  });

  final int id;
  final String name;
  final String url;
  final String? contentType;
  final int? sizeBytes;

  factory TtFileRef.fromJson(Map<String, dynamic> j) => TtFileRef(
        id: _int(j['id']),
        name: _str(j['name'], 'File'),
        url: _str(j['url']),
        contentType: _strOrNull(j['contentType']),
        sizeBytes: _intOrNull(j['sizeBytes']),
      );

  static TtFileRef? maybe(dynamic v) {
    final m = _map(v);
    return m == null ? null : TtFileRef.fromJson(m);
  }
}

/// A question as served to learners — options only, never the answer.
class TtQuestion {
  const TtQuestion({required this.id, required this.question, required this.options});
  final int id;
  final String question;
  final List<String> options;

  factory TtQuestion.fromJson(Map<String, dynamic> j) => TtQuestion(
        id: _int(j['id']),
        question: _str(j['question']),
        options: _strings(j['options']),
      );
}

// ───────────────────────────── home ─────────────────────────────

class TtAnnouncement {
  const TtAnnouncement({
    required this.id,
    required this.kind,
    required this.message,
    required this.images,
    this.updatedAt,
  });
  final int id;
  final String kind; // HOME | ACTIVITY
  final String message;
  final List<TtFileRef> images;
  final DateTime? updatedAt;

  factory TtAnnouncement.fromJson(Map<String, dynamic> j) => TtAnnouncement(
        id: _int(j['id']),
        kind: _str(j['kind']),
        message: _str(j['message']),
        images: _maps(j['images']).map(TtFileRef.fromJson).toList(),
        updatedAt: _date(j['updatedAt']),
      );

  static TtAnnouncement? maybe(dynamic v) {
    final m = _map(v);
    return m == null ? null : TtAnnouncement.fromJson(m);
  }
}

class TtStats {
  const TtStats({
    this.videosCompleted = 0,
    this.contentsSeen = 0,
    this.testsPassed = 0,
    this.attendanceCount = 0,
    this.avgScore,
  });
  final int videosCompleted;
  final int contentsSeen;
  final int testsPassed;
  final int attendanceCount;
  final double? avgScore;

  factory TtStats.fromJson(Map<String, dynamic> j) => TtStats(
        videosCompleted: _int(j['videosCompleted']),
        contentsSeen: _int(j['contentsSeen']),
        testsPassed: _int(j['testsPassed']),
        attendanceCount: _int(j['attendanceCount']),
        avgScore: _doubleOrNull(j['avgScore']),
      );
}

class TtRecentItem {
  const TtRecentItem({required this.type, required this.title, this.at, this.detail});
  final String type; // TEST | CONTENT | ATTENDANCE
  final String title;
  final DateTime? at;
  final String? detail;

  factory TtRecentItem.fromJson(Map<String, dynamic> j) => TtRecentItem(
        type: _str(j['type']),
        title: _str(j['title']),
        at: _date(j['at']),
        detail: _strOrNull(j['detail']),
      );
}

class TtHome {
  const TtHome({
    this.homeAnnouncement,
    this.activityAnnouncement,
    this.stats = const TtStats(),
    this.continueWatching = const [],
    this.recent = const [],
  });
  final TtAnnouncement? homeAnnouncement;
  final TtAnnouncement? activityAnnouncement;
  final TtStats stats;
  final List<TtContentCard> continueWatching;
  final List<TtRecentItem> recent;

  factory TtHome.fromJson(Map<String, dynamic> j) {
    final ann = _map(j['announcements']) ?? const {};
    return TtHome(
      homeAnnouncement: TtAnnouncement.maybe(ann['home']),
      activityAnnouncement: TtAnnouncement.maybe(ann['activity']),
      stats: TtStats.fromJson(_map(j['stats']) ?? const {}),
      continueWatching: _maps(j['continueWatching']).map(TtContentCard.fromJson).toList(),
      recent: _maps(j['recent']).map(TtRecentItem.fromJson).toList(),
    );
  }
}

// ───────────────────────────── knowledge hub ─────────────────────────────

class TtHubSubcategory {
  const TtHubSubcategory({required this.name, this.total = 0, this.completed = 0});
  final String name;
  final int total;
  final int completed;

  factory TtHubSubcategory.fromJson(Map<String, dynamic> j) => TtHubSubcategory(
        name: _str(j['name']),
        total: _int(j['total']),
        completed: _int(j['completed']),
      );
}

class TtHubSection {
  const TtHubSection({
    required this.section,
    required this.label,
    this.total = 0,
    this.completed = 0,
    this.subcategories = const [],
  });
  final String section;
  final String label;
  final int total;
  final int completed;
  final List<TtHubSubcategory> subcategories;

  double get progress => total == 0 ? 0 : (completed / total).clamp(0, 1).toDouble();

  factory TtHubSection.fromJson(Map<String, dynamic> j) => TtHubSection(
        section: _str(j['section']),
        label: _str(j['label'], _str(j['section'])),
        total: _int(j['total']),
        completed: _int(j['completed']),
        subcategories: _maps(j['subcategories']).map(TtHubSubcategory.fromJson).toList(),
      );
}

class TtChapter {
  const TtChapter({required this.title, required this.at});
  final String title;

  /// Start, in seconds.
  final int at;

  factory TtChapter.fromJson(Map<String, dynamic> j) =>
      TtChapter(title: _str(j['title']), at: _int(j['at']));
}

/// `ContentCard` — one item of the Knowledge Hub.
class TtContentCard {
  const TtContentCard({
    required this.id,
    required this.section,
    required this.title,
    required this.kind,
    required this.status,
    this.category,
    this.subcategory,
    this.description,
    this.language,
    this.file,
    this.thumbnail,
    this.hasQuiz = false,
    this.questionCount = 0,
    this.quizPassed,
    this.publishedAt,
  });

  final int id;
  final String section;
  final String? category;
  final String? subcategory;
  final String title;
  final String? description;
  final String? language;
  final String kind; // VIDEO | PDF | IMAGE | FILE
  final TtFileRef? file;
  final TtFileRef? thumbnail;
  final bool hasQuiz;
  final int questionCount;
  final String status; // NEW | STARTED | COMPLETED
  final bool? quizPassed;
  final DateTime? publishedAt;

  bool get isVideo => kind == 'VIDEO';
  bool get isCompleted => status == 'COMPLETED';
  bool get isStarted => status == 'STARTED';

  factory TtContentCard.fromJson(Map<String, dynamic> j) => TtContentCard(
        id: _int(j['id']),
        section: _str(j['section']),
        category: _strOrNull(j['category']),
        subcategory: _strOrNull(j['subcategory']),
        title: _str(j['title']),
        description: _strOrNull(j['description']),
        language: _strOrNull(j['language']),
        kind: _str(j['kind'], 'FILE').toUpperCase(),
        file: TtFileRef.maybe(j['file']),
        thumbnail: TtFileRef.maybe(j['thumbnail']),
        hasQuiz: _bool(j['hasQuiz']),
        questionCount: _int(j['questionCount']),
        status: _str(j['status'], 'NEW').toUpperCase(),
        quizPassed: _boolOrNull(j['quizPassed']),
        publishedAt: _date(j['publishedAt']),
      );

  TtContentCard copyWith({String? status, bool? quizPassed}) => TtContentCard(
        id: id,
        section: section,
        category: category,
        subcategory: subcategory,
        title: title,
        description: description,
        language: language,
        kind: kind,
        file: file,
        thumbnail: thumbnail,
        hasQuiz: hasQuiz,
        questionCount: questionCount,
        status: status ?? this.status,
        quizPassed: quizPassed ?? this.quizPassed,
        publishedAt: publishedAt,
      );
}

/// `GET /content/{id}` — the card plus key points, chapters and quiz questions.
class TtContentDetail {
  const TtContentDetail({
    required this.card,
    this.keyPoints = const [],
    this.chapters = const [],
    this.questions = const [],
  });
  final TtContentCard card;
  final List<String> keyPoints;
  final List<TtChapter> chapters;
  final List<TtQuestion> questions;

  factory TtContentDetail.fromJson(Map<String, dynamic> j) {
    final kp = j['keyPoints'];
    return TtContentDetail(
      card: TtContentCard.fromJson(j),
      // Contract says a list; tolerate the stored newline-separated text too.
      keyPoints: (kp is String ? kp.split('\n') : _strings(kp))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      chapters: _maps(j['chapters']).map(TtChapter.fromJson).toList()
        ..sort((a, b) => a.at.compareTo(b.at)),
      questions: _maps(j['questions']).map(TtQuestion.fromJson).toList(),
    );
  }
}

class TtQuizReview {
  const TtQuizReview({required this.questionId, this.selected, this.correct});
  final int questionId;
  final int? selected;
  final int? correct;
  bool get isCorrect => selected != null && selected == correct;

  factory TtQuizReview.fromJson(Map<String, dynamic> j) => TtQuizReview(
        questionId: _int(j['questionId']),
        selected: _intOrNull(j['selected']),
        correct: _intOrNull(j['correct']),
      );
}

/// `POST /content/{id}/quiz` result.
class TtQuizResult {
  const TtQuizResult({
    required this.score,
    required this.total,
    required this.percent,
    required this.passed,
    this.review = const [],
  });
  final int score;
  final int total;
  final double percent;
  final bool passed;
  final List<TtQuizReview> review;

  factory TtQuizResult.fromJson(Map<String, dynamic> j) => TtQuizResult(
        score: _int(j['score']),
        total: _int(j['total']),
        percent: _double(j['percent']),
        passed: _bool(j['passed']),
        review: _maps(j['review']).map(TtQuizReview.fromJson).toList(),
      );
}

// ───────────────────────────── tests ─────────────────────────────

class TtTestCard {
  const TtTestCard({
    required this.id,
    required this.code,
    required this.title,
    this.category,
    this.questionCount = 0,
    this.passPercent = 75,
    this.maxAttempts,
    this.attemptsUsed = 0,
    this.attemptsRemaining,
    this.bestPercent,
    this.passed = false,
    this.locked = false,
    this.certificateEnabled = false,
    this.intro,
  });

  final int id;
  final String code;
  final String title;
  final String? category;
  final int questionCount;
  final double passPercent;

  /// null = unlimited.
  final int? maxAttempts;
  final int attemptsUsed;

  /// null = unlimited.
  final int? attemptsRemaining;
  final double? bestPercent;
  final bool passed;
  final bool locked;
  final bool certificateEnabled;
  final String? intro;

  factory TtTestCard.fromJson(Map<String, dynamic> j) => TtTestCard(
        id: _int(j['id']),
        code: _str(j['code']),
        title: _str(j['title']),
        category: _strOrNull(j['category']),
        questionCount: _int(j['questionCount']),
        passPercent: _double(j['passPercent'], 75),
        maxAttempts: _intOrNull(j['maxAttempts']),
        attemptsUsed: _int(j['attemptsUsed']),
        attemptsRemaining: _intOrNull(j['attemptsRemaining']),
        bestPercent: _doubleOrNull(j['bestPercent']),
        passed: _bool(j['passed']),
        locked: _bool(j['locked']),
        certificateEnabled: _bool(j['certificateEnabled']),
        intro: _strOrNull(j['intro']),
      );

  /// "2 of 3 attempts left", "Unlimited attempts", "No attempts left".
  String get attemptsLabel {
    if (maxAttempts == null) {
      return attemptsUsed == 0
          ? 'Unlimited attempts'
          : '$attemptsUsed ${attemptsUsed == 1 ? 'attempt' : 'attempts'} · unlimited';
    }
    final left = attemptsRemaining ?? (maxAttempts! - attemptsUsed).clamp(0, maxAttempts!);
    if (left <= 0) return 'No attempts left';
    return '$left of $maxAttempts ${maxAttempts == 1 ? 'attempt' : 'attempts'} left';
  }
}

class TtTestDetail {
  const TtTestDetail({required this.card, this.questions = const []});
  final TtTestCard card;
  final List<TtQuestion> questions;

  factory TtTestDetail.fromJson(Map<String, dynamic> j) => TtTestDetail(
        card: TtTestCard.fromJson(j),
        questions: _maps(j['questions']).map(TtQuestion.fromJson).toList(),
      );
}

class TtTestReview {
  const TtTestReview({
    required this.questionId,
    required this.question,
    this.selected,
    this.correct,
    this.isCorrect = false,
  });
  final int questionId;
  final String question;
  final int? selected;

  /// May be null when the test hides the right answers.
  final int? correct;
  final bool isCorrect;

  factory TtTestReview.fromJson(Map<String, dynamic> j) => TtTestReview(
        questionId: _int(j['questionId']),
        question: _str(j['question']),
        selected: _intOrNull(j['selected']),
        correct: _intOrNull(j['correct']),
        isCorrect: _bool(j['isCorrect']),
      );
}

/// `POST /tests/{id}/submit` result.
class TtTestResult {
  const TtTestResult({
    required this.attemptId,
    required this.score,
    required this.total,
    required this.percent,
    required this.passed,
    this.attemptsUsed = 0,
    this.attemptsRemaining,
    this.locked = false,
    this.duplicate = false,
    this.showScore = true,
    this.review,
  });
  final int attemptId;
  final int score;
  final int total;
  final double percent;
  final bool passed;
  final int attemptsUsed;
  final int? attemptsRemaining;
  final bool locked;
  final bool duplicate;
  final bool showScore;
  final List<TtTestReview>? review;

  factory TtTestResult.fromJson(Map<String, dynamic> j) => TtTestResult(
        attemptId: _int(j['attemptId']),
        score: _int(j['score']),
        total: _int(j['total']),
        percent: _double(j['percent']),
        passed: _bool(j['passed']),
        attemptsUsed: _int(j['attemptsUsed']),
        attemptsRemaining: _intOrNull(j['attemptsRemaining']),
        locked: _bool(j['locked']),
        duplicate: _bool(j['duplicate']),
        showScore: _bool(j['showScore'], true),
        review: j['review'] is List ? _maps(j['review']).map(TtTestReview.fromJson).toList() : null,
      );
}

class TtTestAttempt {
  const TtTestAttempt({
    required this.attemptId,
    required this.testId,
    required this.testTitle,
    this.score = 0,
    this.total = 0,
    this.percent = 0,
    this.passed = false,
    this.completedAt,
    this.certificateAvailable = false,
  });
  final int attemptId;
  final int testId;
  final String testTitle;
  final int score;
  final int total;
  final double percent;
  final bool passed;
  final DateTime? completedAt;
  final bool certificateAvailable;

  factory TtTestAttempt.fromJson(Map<String, dynamic> j) => TtTestAttempt(
        attemptId: _int(j['attemptId']),
        testId: _int(j['testId']),
        testTitle: _str(j['testTitle']),
        score: _int(j['score']),
        total: _int(j['total']),
        percent: _double(j['percent']),
        passed: _bool(j['passed']),
        completedAt: _date(j['completedAt']),
        certificateAvailable: _bool(j['certificateAvailable']),
      );
}

// ───────────────────────────── certificates ─────────────────────────────

class TtCertificate {
  const TtCertificate({
    required this.kind,
    required this.subjectId,
    required this.title,
    this.earnedAt,
  });
  final String kind; // TEST | CONTENT
  final int subjectId;
  final String title;
  final DateTime? earnedAt;

  bool get isTest => kind == 'TEST';

  factory TtCertificate.fromJson(Map<String, dynamic> j) => TtCertificate(
        kind: _str(j['kind'], 'TEST').toUpperCase(),
        subjectId: _int(j['subjectId']),
        title: _str(j['title']),
        earnedAt: _date(j['earnedAt']),
      );
}

/// The attempt whose certificate a TEST [TtCertificate] stands for. The
/// download endpoint takes an attemptId; `subjectId` is matched as an attempt
/// id first and, failing that, as a test id (latest passed attempt wins).
TtTestAttempt? attemptForCertificate(TtCertificate c, List<TtTestAttempt> attempts) {
  final eligible = attempts.where((a) => a.passed && a.certificateAvailable).toList();
  for (final a in eligible) {
    if (a.attemptId == c.subjectId) return a;
  }
  final forTest = eligible.where((a) => a.testId == c.subjectId).toList()
    ..sort((a, b) => (b.completedAt ?? DateTime(0)).compareTo(a.completedAt ?? DateTime(0)));
  return forTest.isEmpty ? null : forTest.first;
}

// ───────────────────────────── attendance ─────────────────────────────

class TtAttendanceOptions {
  const TtAttendanceOptions({
    required this.trainingTypes,
    required this.meetingTypes,
    required this.dayRequiredFor,
    required this.days,
  });
  final List<String> trainingTypes;
  final List<String> meetingTypes;
  final List<String> dayRequiredFor;
  final List<String> days;

  /// Defaults from the design doc, used when the server sends an empty list.
  static const fallback = TtAttendanceOptions(
    trainingTypes: [
      'Induction Training',
      'Product & Process Training',
      'Role Based Training',
      'Refresher Training',
      'CB Training',
      'Soft Skill Training',
      'Circular & Policy Training',
      'Other Need Based Training',
    ],
    meetingTypes: [
      'Regional Meeting',
      'HO/CO Level Meeting',
      'OPS Related Meeting',
      'Business Related Meeting',
      'Audit Related Meeting',
      'HR Related Meeting',
      'IT Related Meeting',
      'Administration Related Meeting',
      'Application Related Meeting',
      'Application Business Related Meeting',
      'BM Review Meeting',
      'AM Review Meeting',
      'DM Review Meeting',
      'RM Review Meeting',
      kOtherMeeting,
    ],
    dayRequiredFor: ['Induction Training', 'Role Based Training'],
    days: ['Day 1', 'Day 2', 'Day 3'],
  );

  factory TtAttendanceOptions.fromJson(Map<String, dynamic> j) {
    List<String> or(List<String> v, List<String> d) => v.isEmpty ? d : v;
    return TtAttendanceOptions(
      trainingTypes: or(_strings(j['trainingTypes']), fallback.trainingTypes),
      meetingTypes: or(_strings(j['meetingTypes']), fallback.meetingTypes),
      dayRequiredFor: or(_strings(j['dayRequiredFor']), fallback.dayRequiredFor),
      days: or(_strings(j['days']), fallback.days),
    );
  }
}

const kOtherMeeting = 'Other Meeting';

/// What the learner fills in on the attendance form.
class TtAttendanceDraft {
  TtAttendanceDraft({required this.category, required this.mode});

  final String category; // TRAINING | MEETING
  final String mode; // ONLINE | OFFLINE
  String? type;
  String trainingCode = '';
  DateTime? trainingDate;
  String trainerName1 = '';
  String trainerName2 = '';
  String venue = '';
  String otherMeetingName = '';
  String? day;

  bool get isMeeting => category == 'MEETING';
  bool get isOffline => mode == 'OFFLINE';
  bool get asksVenue => !isMeeting && isOffline;
  bool get asksOtherName => isMeeting && type == kOtherMeeting;
  bool asksDay(List<String> dayRequiredFor) =>
      isMeeting || (type != null && dayRequiredFor.contains(type));

  /// Every problem with the form, in on-screen order; empty when it can be sent.
  List<String> problems(List<String> dayRequiredFor, {DateTime? now}) {
    final out = <String>[];
    if (type == null || type!.trim().isEmpty) {
      out.add(isMeeting ? 'Select the type of meeting.' : 'Select the type of training.');
    }
    if (asksOtherName && otherMeetingName.trim().isEmpty) {
      out.add('Other Meeting Name is required.');
    }
    final today = now ?? DateTime.now();
    final endOfToday = DateTime(today.year, today.month, today.day, 23, 59, 59);
    final label = isMeeting ? 'Meeting Date' : 'Training Date';
    if (trainingDate == null) {
      out.add('$label is required.');
    } else if (trainingDate!.isAfter(endOfToday)) {
      out.add('$label cannot be in the future.');
    }
    if (!isMeeting) {
      final code = trainingCode.trim();
      if (code.isEmpty) {
        out.add('Training Code is required.');
      } else if (!RegExp(r'^\d+$').hasMatch(code)) {
        out.add('Training Code must contain numbers only.');
      }
      if (trainerName1.trim().isEmpty) out.add('Trainer Name 1 is required.');
      if (asksVenue && venue.trim().isEmpty) out.add('Training Venue / Place is required.');
    }
    if (asksDay(dayRequiredFor) && (day == null || day!.isEmpty)) out.add('Day is required.');
    return out;
  }

  Map<String, dynamic> toJson(String clientSubmissionId, List<String> dayRequiredFor) {
    String? opt(String s) => s.trim().isEmpty ? null : s.trim();
    final d = trainingDate;
    return {
      'clientSubmissionId': clientSubmissionId,
      'category': category,
      'mode': mode,
      'type': type,
      if (d != null)
        'trainingDate':
            '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      if (!isMeeting) 'trainingCode': opt(trainingCode),
      if (!isMeeting) 'trainerName1': opt(trainerName1),
      if (!isMeeting) 'trainerName2': opt(trainerName2),
      if (asksVenue) 'venue': opt(venue),
      if (asksOtherName) 'otherMeetingName': opt(otherMeetingName),
      if (asksDay(dayRequiredFor)) 'day': day,
    };
  }
}

class TtAttendanceRow {
  const TtAttendanceRow({
    required this.id,
    required this.category,
    required this.mode,
    required this.type,
    this.employeeId,
    this.employeeName,
    this.employeeCode,
    this.branchName,
    this.trainingName,
    this.trainingCode,
    this.trainingDate,
    this.trainerName1,
    this.trainerName2,
    this.venue,
    this.otherMeetingName,
    this.day,
    this.markedByName,
    this.submittedAt,
  });

  final int id;
  final int? employeeId;
  final String? employeeName;
  final String? employeeCode;
  final String? branchName;
  final String category;
  final String mode;
  final String type;
  final String? trainingName;
  final String? trainingCode;
  final DateTime? trainingDate;
  final String? trainerName1;
  final String? trainerName2;
  final String? venue;
  final String? otherMeetingName;
  final String? day;
  final String? markedByName;
  final DateTime? submittedAt;

  bool get isMeeting => category == 'MEETING';

  /// Best name to show: other-meeting name, then training name, then type.
  String get displayName => otherMeetingName ?? trainingName ?? type;

  factory TtAttendanceRow.fromJson(Map<String, dynamic> j) => TtAttendanceRow(
        id: _int(j['id']),
        employeeId: _intOrNull(j['employeeId']),
        employeeName: _strOrNull(j['employeeName']),
        employeeCode: _strOrNull(j['employeeCode']),
        branchName: _strOrNull(j['branchName']),
        category: _str(j['category']).toUpperCase(),
        mode: _str(j['mode']).toUpperCase(),
        type: _str(j['type']),
        trainingName: _strOrNull(j['trainingName']),
        trainingCode: _strOrNull(j['trainingCode']),
        trainingDate: _date(j['trainingDate']),
        trainerName1: _strOrNull(j['trainerName1']),
        trainerName2: _strOrNull(j['trainerName2']),
        venue: _strOrNull(j['venue']),
        otherMeetingName: _strOrNull(j['otherMeetingName']),
        day: _strOrNull(j['day']),
        markedByName: _strOrNull(j['markedByName']),
        submittedAt: _date(j['submittedAt']),
      );
}

// ───────────────────────────── video watch rule ─────────────────────────────

/// The Nava Learning watch rule, kept free of the player so it can be tested:
/// a video counts as watched only when playback really reaches its end, and
/// until that first full watch the learner cannot seek past the furthest
/// point actually played.
class TtWatchTracker {
  TtWatchTracker({required this.alreadyWatched});

  /// True when the server already has this video COMPLETED (seeking is free).
  bool alreadyWatched;
  Duration furthest = Duration.zero;
  Duration duration = Duration.zero;

  bool get freeSeek => alreadyWatched;

  /// Feed every player tick. Only positions seen while playing count.
  void observe(Duration position, Duration total, {required bool playing}) {
    if (total > duration) duration = total;
    if (playing && position > furthest) furthest = position;
  }

  /// Where a seek to [target] is allowed to land, given the [current] position.
  Duration clampSeek(Duration target, Duration current) {
    if (target < Duration.zero) return Duration.zero;
    if (freeSeek) return duration > Duration.zero && target > duration ? duration : target;
    final limit = current > furthest ? current : furthest;
    return target > limit ? limit : target;
  }

  /// Whether the player reporting "completed" is a real end: a real duration and
  /// playback observed through at least 90% of it (players report completion on
  /// some failed or instantly-ended playbacks too).
  bool isRealEnd() {
    if (duration < const Duration(seconds: 1)) return false;
    return furthest.inMilliseconds >= duration.inMilliseconds * 0.9;
  }

  double get watchedFraction => duration.inMilliseconds <= 0
      ? 0
      : (furthest.inMilliseconds / duration.inMilliseconds).clamp(0, 1).toDouble();
}
