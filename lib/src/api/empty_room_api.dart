import '../model/campus_models.dart';
import 'campus_paged_client.dart';

class EmptyRoomApi {
  EmptyRoomApi({CampusPagedClient? client})
      : _client = client ?? CampusPagedClient();

  static const path =
      '/jwglxt/cdjy/cdjy_cxKxcdlb.html?doType=query&gnmkdm=N2155';

  static const campuses = <(String, String)>[
    ('2', '西校区'),
    ('1', '东校区'),
  ];

  final CampusPagedClient _client;

  Future<EmptyRoomPage> fetchEmptyRooms({
    required String sessionCookie,
    required String yearCode,
    required String semesterCode,
    required EmptyRoomQuery query,
  }) async {
    final week = query.week.clamp(1, 30);
    final weekday = query.weekday.clamp(1, 7);
    final periods = (query.periods.where((p) => p >= 1 && p <= 12).toList()
          ..sort())
        .toSet();
    if (periods.isEmpty) {
      throw ArgumentError('至少选择一节课');
    }

    final zcd = 1 << (week - 1);
    final jcd = periods.fold<int>(0, (acc, p) => acc | (1 << (p - 1)));

    final json = await _client.postPage(
      pathAndQuery: path,
      sessionCookie: sessionCookie,
      form: CampusPagedClient.pagingForm(
        page: query.page,
        pageSize: query.pageSize,
        sortName: 'cdbh ',
        sortOrder: 'asc',
        time: 0,
        extra: {
          'xqh_id': query.campusId,
          'xnm': yearCode,
          'xqm': semesterCode,
          'cdlb_id': '',
          'cdejlb_id': '',
          'qszws': '',
          'jszws': '',
          'cdmc': '',
          'lh': '',
          'jyfs': '0',
          'cdjylx': '',
          'sfbhkc': '',
          'sfkpk': '',
          'sfkjy': '',
          'zcd': zcd.toString(),
          'xqj': weekday.toString(),
          'jcd': jcd.toString(),
        },
      ),
      serviceLabel: '空教室',
    );

    final itemsArr = CampusPagedClient.itemsOf(json);
    final items = <EmptyRoomItem>[];
    for (final raw in itemsArr) {
      if (raw is! Map) continue;
      items.add(_parseItem(Map<String, dynamic>.from(raw)));
    }
    final normalized = query.copyWith(
      week: week,
      weekday: weekday,
      periods: periods,
    );
    return EmptyRoomPage(
      items: items,
      total: CampusPagedClient.totalOf(json, fallback: items.length),
      page: CampusPagedClient.intOf(json, 'currentPage', query.page),
      pageSize: CampusPagedClient.intOf(json, 'pageSize', query.pageSize),
      query: normalized,
    );
  }

  EmptyRoomItem _parseItem(Map<String, dynamic> obj) {
    final id = _text(obj, 'cd_id').isNotEmpty
        ? _text(obj, 'cd_id')
        : _text(obj, 'cdbh');
    return EmptyRoomItem(
      id: id,
      name: _text(obj, 'cdmc').isEmpty ? '未命名教室' : _text(obj, 'cdmc'),
      code: _text(obj, 'cdbh'),
      building: _text(obj, 'jxlmc'),
      seats: int.tryParse(_text(obj, 'zws')),
      category: _text(obj, 'cdlbmc'),
      campus: _text(obj, 'xqmc'),
      borrowable: _text(obj, 'sfkjy') == '是',
    );
  }

  static String _text(Map<String, dynamic> obj, String key) {
    if (!obj.containsKey(key) || obj[key] == null) return '';
    final v = obj[key].toString().trim();
    return v == 'null' ? '' : v;
  }

  void close() => _client.close();
}
