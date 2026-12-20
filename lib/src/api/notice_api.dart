import '../model/campus_models.dart';
import 'campus_paged_client.dart';

class NoticeApi {
  NoticeApi({CampusPagedClient? client}) : _client = client ?? CampusPagedClient();

  static const path = '/jwglxt/xtgl/xwck_cxMoreXwList.html?doType=query';

  final CampusPagedClient _client;

  Future<NoticePage> fetchNotices({
    required String sessionCookie,
    int page = 1,
    int pageSize = 20,
  }) async {
    final json = await _client.postPage(
      pathAndQuery: path,
      sessionCookie: sessionCookie,
      form: CampusPagedClient.pagingForm(
        page: page,
        pageSize: pageSize,
        sortName: ' ',
        sortOrder: 'desc',
      ),
      serviceLabel: '教务通知',
    );
    final itemsArr = CampusPagedClient.itemsOf(json);
    final items = <NoticeItem>[];
    for (final raw in itemsArr) {
      if (raw is! Map) continue;
      items.add(_parseItem(Map<String, dynamic>.from(raw)));
    }
    return NoticePage(
      items: items,
      total: CampusPagedClient.totalOf(json, fallback: items.length),
      page: CampusPagedClient.intOf(json, 'currentPage', page),
      pageSize: CampusPagedClient.intOf(json, 'pageSize', pageSize),
    );
  }

  NoticeItem _parseItem(Map<String, dynamic> obj) {
    final title = _text(obj, 'xwbtqc').isNotEmpty
        ? _text(obj, 'xwbtqc')
        : _text(obj, 'xwbt');
    final html = _text(obj, 'fbnr');
    final id = _text(obj, 'xwbh').isNotEmpty
        ? _text(obj, 'xwbh')
        : '$title${_text(obj, 'fbsj')}';
    return NoticeItem(
      id: id,
      title: title.isEmpty ? '无标题通知' : title,
      publishedAt: _text(obj, 'fbsj'),
      publisher: _text(obj, 'fbrxm').isNotEmpty
          ? _text(obj, 'fbrxm')
          : _text(obj, 'fbr'),
      source: _text(obj, 'ly'),
      pinned: _text(obj, 'sfzd') == '1',
      unread: _text(obj, 'sfyd') != '1',
      htmlBody: html,
      plainBody: htmlToPlain(html),
    );
  }

  static String htmlToPlain(String html) {
    if (html.trim().isEmpty) return '';
    return html
        .replaceAll(
          RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false, dotAll: true),
          ' ',
        )
        .replaceAll(
          RegExp(r'<style[^>]*>.*?</style>', caseSensitive: false, dotAll: true),
          ' ',
        )
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</div>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
          final code = int.tryParse(m.group(1)!);
          if (code == null) return ' ';
          return String.fromCharCode(code);
        })
        .replaceAll(RegExp(r'[ \t\x0B\f\r]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static String _text(Map<String, dynamic> obj, String key) {
    if (!obj.containsKey(key) || obj[key] == null) return '';
    final v = obj[key].toString().trim();
    return v == 'null' ? '' : v;
  }

  void close() => _client.close();
}
