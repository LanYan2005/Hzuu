import '../model/campus_models.dart';
import 'campus_paged_client.dart';

class ExamApi {
  ExamApi({CampusPagedClient? client}) : _client = client ?? CampusPagedClient();

  static const path =
      '/jwglxt/kwgl/kscx_cxXsksxxIndex.html?doType=query&gnmkdm=N358105';

  static final _kssjRegex = RegExp(
    r'(\d{4}-\d{2}-\d{2})\((\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})\)',
  );

  final CampusPagedClient _client;

  Future<ExamPage> fetchExams({
    required String sessionCookie,
    required String yearCode,
    required String semesterCode,
    bool previousYear = false,
    int pageSize = 50,
  }) async {
    final String targetYear;
    if (previousYear) {
      final y = int.tryParse(yearCode);
      if (y == null) {
        return ExamPage(
          items: const [],
          total: 0,
          yearCode: yearCode,
          semesterCode: semesterCode,
          termLabel: '上学年',
          fellBack: true,
        );
      }
      targetYear = '${y - 1}';
    } else {
      targetYear = yearCode;
    }
    final page = await _fetchTerm(
      sessionCookie: sessionCookie,
      yearCode: targetYear,
      semesterCode: semesterCode,
      pageSize: pageSize,
    );
    return ExamPage(
      items: page.items,
      total: page.total,
      yearCode: page.yearCode,
      semesterCode: page.semesterCode,
      termLabel: page.termLabel,
      batchName: page.batchName,
      fellBack: previousYear,
    );
  }

  Future<ExamPage> _fetchTerm({
    required String sessionCookie,
    required String yearCode,
    required String semesterCode,
    required int pageSize,
  }) async {
    final all = <ExamItem>[];
    var page = 1;
    var total = 0;
    var termLabel = '';
    var batchName = '';
    for (var guard = 0; guard < 20; guard++) {
      final json = await _client.postPage(
        pathAndQuery: path,
        sessionCookie: sessionCookie,
        form: CampusPagedClient.pagingForm(
          page: page,
          pageSize: pageSize,
          sortName: ' ',
          sortOrder: 'asc',
          time: page,
          extra: {
            'xnm': yearCode,
            'xqm': semesterCode,
            'ksmcdmb_id': '',
            'kch': '',
            'kc': '',
            'ksrq': '',
            'kkbm_id': '',
          },
        ),
        serviceLabel: '考试时间',
      );
      final itemsArr = CampusPagedClient.itemsOf(json);
      total = CampusPagedClient.totalOf(json, fallback: itemsArr.length);
      for (final raw in itemsArr) {
        if (raw is! Map) continue;
        final item = _parseItem(Map<String, dynamic>.from(raw));
        if (termLabel.isEmpty) {
          termLabel = [item.yearName, item.termName]
              .where((e) => e.isNotEmpty)
              .join(' · ');
          if (termLabel.isEmpty) termLabel = '$yearCode / $semesterCode';
        }
        if (batchName.isEmpty && item.batchName.isNotEmpty) {
          batchName = item.batchName;
        }
        all.add(item);
      }
      if (all.length >= total || itemsArr.isEmpty) break;
      page++;
    }
    all.sort((a, b) {
      final as = a.startAt ?? DateTime.fromMillisecondsSinceEpoch(8640000000000000);
      final bs = b.startAt ?? DateTime.fromMillisecondsSinceEpoch(8640000000000000);
      final c = as.compareTo(bs);
      if (c != 0) return c;
      return a.courseName.compareTo(b.courseName);
    });
    return ExamPage(
      items: all,
      total: total < all.length ? all.length : total,
      yearCode: yearCode,
      semesterCode: semesterCode,
      termLabel: termLabel.isEmpty ? '$yearCode 学年' : termLabel,
      batchName: batchName,
    );
  }

  ExamItem _parseItem(Map<String, dynamic> obj) {
    final rawTime = _text(obj, 'kssj');
    final parsed = parseKssj(rawTime);
    final xq = _text(obj, 'xqmmc');
    return ExamItem(
      courseName: _text(obj, 'kcmc').isEmpty ? '未命名课程' : _text(obj, 'kcmc'),
      courseCode: _text(obj, 'kch'),
      rawTime: rawTime,
      place: _text(obj, 'cdmc'),
      campus: _text(obj, 'cdxqmc').isNotEmpty
          ? _text(obj, 'cdxqmc')
          : _text(obj, 'xqmc'),
      batchName: _text(obj, 'ksmc'),
      examMethod: _text(obj, 'ksfs'),
      yearName: _text(obj, 'xnmc'),
      termName: xq.isEmpty ? '' : '第$xq学期',
      credit: double.tryParse(_text(obj, 'xf')),
      className: _text(obj, 'jxbmc'),
      startAt: parsed?.$1,
      endAt: parsed?.$2,
    );
  }

  /// 距考试开始的整天数；[startAt] 为空返回 null。
  static int? daysUntil(DateTime? startAt, [DateTime? now]) {
    if (startAt == null) return null;
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final examDay = DateTime(startAt.year, startAt.month, startAt.day);
    return examDay.difference(today).inDays;
  }

  static (DateTime, DateTime)? parseKssj(String raw) {
    final m = _kssjRegex.firstMatch(raw.trim());
    if (m == null) return null;
    try {
      final date = DateTime.parse(m.group(1)!);
      final startParts = m.group(2)!.split(':');
      final endParts = m.group(3)!.split(':');
      final start = DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );
      final end = DateTime(
        date.year,
        date.month,
        date.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );
      return (start, end);
    } catch (_) {
      return null;
    }
  }

  static String _text(Map<String, dynamic> obj, String key) {
    if (!obj.containsKey(key) || obj[key] == null) return '';
    final v = obj[key].toString().trim();
    return v == 'null' ? '' : v;
  }

  void close() => _client.close();
}
