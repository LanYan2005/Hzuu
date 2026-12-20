class NoticeItem {
  const NoticeItem({
    required this.id,
    required this.title,
    required this.publishedAt,
    required this.publisher,
    this.source = '',
    this.pinned = false,
    this.unread = false,
    this.htmlBody = '',
    this.plainBody = '',
  });

  final String id;
  final String title;
  final String publishedAt;
  final String publisher;
  final String source;
  final bool pinned;
  final bool unread;
  final String htmlBody;
  final String plainBody;
}

class NoticePage {
  const NoticePage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });

  final List<NoticeItem> items;
  final int total;
  final int page;
  final int pageSize;
}

class GradeItem {
  const GradeItem({
    required this.courseName,
    required this.scoreText,
    this.courseCode = '',
    this.scoreValue,
    this.gpa,
    this.credit,
    this.courseNature = '',
    this.courseCategory = '',
    this.examType = '',
    this.yearName = '',
    this.termName = '',
    this.className = '',
    this.voided = false,
  });

  final String courseName;
  final String courseCode;
  final String scoreText;
  final double? scoreValue;
  final double? gpa;
  final double? credit;
  final String courseNature;
  final String courseCategory;
  final String examType;
  final String yearName;
  final String termName;
  final String className;
  final bool voided;
}

class GradePage {
  const GradePage({
    required this.items,
    required this.total,
    required this.yearCode,
    required this.semesterCode,
    required this.termLabel,
    this.fellBack = false,
  });

  final List<GradeItem> items;
  final int total;
  final String yearCode;
  final String semesterCode;
  final String termLabel;
  final bool fellBack;

  List<GradeItem> get scored =>
      items.where((e) => !e.voided && e.scoreValue != null).toList();

  double? get averageScore {
    final list = scored.map((e) => e.scoreValue!).toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b) / list.length;
  }

  double? get averageGpa {
    final list = scored.map((e) => e.gpa).whereType<double>().toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b) / list.length;
  }

  double? get totalCredits {
    final list = scored.map((e) => e.credit).whereType<double>().toList();
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a + b);
  }
}

class ExamItem {
  const ExamItem({
    required this.courseName,
    required this.rawTime,
    this.courseCode = '',
    this.place = '',
    this.campus = '',
    this.batchName = '',
    this.examMethod = '',
    this.yearName = '',
    this.termName = '',
    this.credit,
    this.className = '',
    this.startAt,
    this.endAt,
  });

  final String courseName;
  final String courseCode;
  final String rawTime;
  final String place;
  final String campus;
  final String batchName;
  final String examMethod;
  final String yearName;
  final String termName;
  final double? credit;
  final String className;
  final DateTime? startAt;
  final DateTime? endAt;
}

class ExamPage {
  const ExamPage({
    required this.items,
    required this.total,
    required this.yearCode,
    required this.semesterCode,
    required this.termLabel,
    this.batchName = '',
    this.fellBack = false,
  });

  final List<ExamItem> items;
  final int total;
  final String yearCode;
  final String semesterCode;
  final String termLabel;
  final String batchName;
  final bool fellBack;

  List<ExamItem> upcoming([DateTime? now]) {
    final n = now ?? DateTime.now();
    return items
        .where((e) => e.startAt == null || e.startAt!.isAfter(n.subtract(const Duration(minutes: 1))))
        .toList();
  }
}

class EmptyRoomQuery {
  const EmptyRoomQuery({
    required this.week,
    required this.weekday,
    required this.periods,
    this.campusId = '2',
    this.page = 1,
    this.pageSize = 30,
  });

  final String campusId;
  final int week;
  final int weekday;
  final Set<int> periods;
  final int page;
  final int pageSize;

  EmptyRoomQuery copyWith({
    String? campusId,
    int? week,
    int? weekday,
    Set<int>? periods,
    int? page,
    int? pageSize,
  }) {
    return EmptyRoomQuery(
      campusId: campusId ?? this.campusId,
      week: week ?? this.week,
      weekday: weekday ?? this.weekday,
      periods: periods ?? this.periods,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }
}

class EmptyRoomItem {
  const EmptyRoomItem({
    required this.id,
    required this.name,
    this.code = '',
    this.building = '',
    this.seats,
    this.category = '',
    this.campus = '',
    this.borrowable = false,
  });

  final String id;
  final String name;
  final String code;
  final String building;
  final int? seats;
  final String category;
  final String campus;
  final bool borrowable;
}

class EmptyRoomPage {
  const EmptyRoomPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.query,
  });

  final List<EmptyRoomItem> items;
  final int total;
  final int page;
  final int pageSize;
  final EmptyRoomQuery query;

  bool get hasMore => page * pageSize < total;
}
