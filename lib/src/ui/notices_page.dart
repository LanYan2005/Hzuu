import 'package:flutter/material.dart';

import '../auth/auth_exception.dart';
import '../model/campus_models.dart';
import '../session/timetable_session.dart';
import 'page_chrome.dart';
import 'theme/campus_theme.dart';

class NoticesPage extends StatefulWidget {
  const NoticesPage({
    super.key,
    required this.session,
    this.onBack,
    this.onSignOut,
  });

  final TimetableSession session;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;

  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  NoticePage? _page;
  String? _error;
  bool _loading = true;
  bool _authFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _authFailed = false;
    });
    try {
      final page = await widget.session.fetchNotices(page: 1, pageSize: 30);
      if (!mounted) return;
      setState(() {
        _page = page;
        _loading = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _authFailed = true;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '通知加载失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _page?.total;
    return CampusPageChrome(
      title: '教务通知',
      subtitle: total == null
          ? '最新校园公告'
          : (total > 0 ? '$total 条最新公告' : '暂无公告'),
      onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
      onSignOut: widget.onSignOut,
      child: _buildBody(CampusTheme.of(context)),
    );
  }

  Widget _buildBody(CampusPalette c) {
    if (_loading && _page == null) {
      return Center(child: CircularProgressIndicator(color: c.primary));
    }
    if (_error != null && _page == null) {
      return CampusAuthErrorPane(
        message: _error!,
        onRetry: _authFailed ? null : _load,
        onReLogin: _authFailed ? widget.onSignOut : null,
      );
    }
    final items = _page!.items;
    if (items.isEmpty) {
      return Center(child: Text('暂无教务通知', style: TextStyle(color: c.muted)));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return CampusSurfaceCard(
            onTap: () => _open(item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (item.pinned)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.tileAmber,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text('置顶',
                            style:
                                TextStyle(color: c.onTileAmber, fontSize: 10)),
                      ),
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.ink,
                          fontWeight:
                              item.unread ? FontWeight.w700 : FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (item.publishedAt.isNotEmpty) item.publishedAt,
                    if (item.publisher.isNotEmpty) item.publisher,
                  ].join(' · '),
                  style: TextStyle(color: c.muted, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _open(NoticeItem item) {
    final c = CampusTheme.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: c.surfaceLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: c.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    item.publishedAt,
                    item.publisher,
                  ].where((e) => e.isNotEmpty).join(' · '),
                  style: TextStyle(color: c.muted, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Text(
                  item.plainBody.isEmpty ? '（无正文）' : item.plainBody,
                  style: TextStyle(color: c.ink, fontSize: 14, height: 1.5),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('知道了',
                        style: TextStyle(
                            color: c.primary, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
