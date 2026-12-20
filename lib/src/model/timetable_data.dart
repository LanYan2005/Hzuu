class Lesson {
  const Lesson({
    required this.name,
    required this.place,
    required this.teacher,
    required this.firstPeriod,
    required this.lastPeriod,
    required this.startsAt,
    required this.endsAt,
    this.practice = false,
    this.weeksLabel,
  });

  final String name;
  final String place;
  final String teacher;
  final int firstPeriod;
  final int lastPeriod;
  final String startsAt;
  final String endsAt;
  final bool practice;
  final String? weeksLabel;

  String get periods => firstPeriod == lastPeriod
      ? '第 $firstPeriod 节'
      : '第 $firstPeriod–$lastPeriod 节';
}

class TimetableWeek {
  const TimetableWeek({
    required this.monday,
    required this.lessonsByDay,
    this.studentName,
    this.className,
    this.termLabel,
    this.weekdays = const {},
  });

  final DateTime monday;
  final Map<int, List<Lesson>> lessonsByDay;
  final String? studentName;
  final String? className;
  final String? termLabel;
  final Map<String, String> weekdays;

  DateTime dateAt(int index) => shiftDate(monday, index);
  List<Lesson> lessonsAt(int index) => lessonsByDay[index] ?? const [];
}

DateTime shiftDate(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

abstract interface class TimetableRepository {
  DateTime get referenceDate;
  String get termLabel;
  int get referenceWeek;
  int get weekCount;
  Future<TimetableWeek> fetchWeek(int week);
}

class DemoTimetableRepository implements TimetableRepository {
  const DemoTimetableRepository();

  @override
  DateTime get referenceDate => DateTime(2026, 11, 18);

  @override
  String get termLabel => '2026–2027 学年 · 第一学期';

  @override
  int get referenceWeek => 12;

  @override
  int get weekCount => 18;

  @override
  Future<TimetableWeek> fetchWeek(int week) async {
    final referenceMonday = shiftDate(referenceDate, 1 - referenceDate.weekday);
    const programming = Lesson(
      name: '数据结构',
      place: '教学楼 A · 302',
      teacher: '李老师',
      firstPeriod: 1,
      lastPeriod: 2,
      startsAt: '08:00',
      endsAt: '09:40',
    );
    const english = Lesson(
      name: '大学英语',
      place: '教学楼 B · 204',
      teacher: '周老师',
      firstPeriod: 3,
      lastPeriod: 4,
      startsAt: '10:00',
      endsAt: '11:40',
    );
    const design = Lesson(
      name: '交互设计实践',
      place: '实验楼 · 506',
      teacher: '陈老师',
      firstPeriod: 5,
      lastPeriod: 6,
      startsAt: '14:30',
      endsAt: '16:10',
      practice: true,
    );
    const math = Lesson(
      name: '线性代数',
      place: '教学楼 A · 205',
      teacher: '黄老师',
      firstPeriod: 3,
      lastPeriod: 4,
      startsAt: '10:00',
      endsAt: '11:40',
    );
    return TimetableWeek(
      monday: shiftDate(referenceMonday, (week - referenceWeek) * 7),
      lessonsByDay: {
        0: const [math, design],
        1: const [english],
        2: [programming, english, if (week.isEven) design],
        3: const [design],
        4: const [programming],
      },
    );
  }
}
