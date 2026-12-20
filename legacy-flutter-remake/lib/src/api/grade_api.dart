import '../model/campus_models.dart';
import 'campus_paged_client.dart';

class GradeApi {
  GradeApi({CampusPagedClient? client}) : _client = client ?? CampusPagedClient();

  static const path =
      '/jwglxt/cjcx/cjcx_cxXsgrcj.html?doType=query&gnmkdm=N305005';

  final CampusPagedClient _client;

  Future<GradePage> fetchGrades({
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
        return GradePage(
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
    return GradePage(
      items: page.items,
      total: page.total,
      yearCode: page.yearCode,
      semesterCode: page.semesterCode,
      termLabel: page.termLabel,
      fellBack: previousYear,
    );
  }

  Future<GradePage> _fetchTerm({
    required String sessionCookie,
    required String yearCode,
    required String semesterCode,
    required int pageSize,
  }) async {
    final all = <GradeItem>[];
    var page = 1;
    var total = 0;
    var termLabel = '';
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
            'sfzgcj': '',
            'cxbkjgcj': '',
            'kcbj': '',
            'pkey': '',
          },
        ),
        serviceLabel: '考试成绩',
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
        all.add(item);
      }
      if (all.length >= total || itemsArr.isEmpty) break;
      page++;
    }
    return GradePage(
      items: all,
      total: total < all.length ? all.length : total,
      yearCode: yearCode,
      semesterCode: semesterCode,
      termLabel: termLabel.isEmpty ? '$yearCode 学年' : termLabel,
    );
  }

  GradeItem _parseItem(Map<String, dynamic> obj) {
    final scoreText = _text(obj, 'cj').isNotEmpty
        ? _text(obj, 'cj')
        : _text(obj, 'bfzcj');
    final xq = _text(obj, 'xqmmc');
    return GradeItem(
      courseName: _text(obj, 'kcmc').isEmpty ? '未命名课程' : _text(obj, 'kcmc'),
      courseCode: _text(obj, 'kch'),
      scoreText: scoreText.isEmpty ? '—' : scoreText,
      scoreValue: double.tryParse(scoreText),
      gpa: double.tryParse(_text(obj, 'jd')),
      credit: double.tryParse(_text(obj, 'xf')),
      courseNature: _text(obj, 'kcxzmc'),
      courseCategory: _text(obj, 'kclbmc'),
      examType: _text(obj, 'ksxz'),
      yearName: _text(obj, 'xnmmc'),
      termName: xq.isEmpty ? '' : '第$xq学期',
      className: _text(obj, 'jxbmc'),
      voided: _text(obj, 'cjsfzf') == '是',
    );
  }

  static String _text(Map<String, dynamic> obj, String key) {
    if (!obj.containsKey(key) || obj[key] == null) return '';
    final v = obj[key].toString().trim();
    return v == 'null' ? '' : v;
  }

  void close() => _client.close();
}
