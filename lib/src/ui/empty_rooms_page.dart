import 'package:flutter/material.dart';

import '../api/empty_room_api.dart';
import '../auth/auth_exception.dart';
import '../model/campus_models.dart';
import '../session/timetable_session.dart';
import 'page_chrome.dart';
import 'theme/campus_theme.dart';

class EmptyRoomsPage extends StatefulWidget {
  const EmptyRoomsPage({
    super.key,
    required this.session,
    this.onBack,
    this.onSignOut,
  });

  final TimetableSession session;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;

  @override
  State<EmptyRoomsPage> createState() => _EmptyRoomsPageState();
}

class _EmptyRoomsPageState extends State<EmptyRoomsPage> {
  String _campusId = '2';
  late int _week;
  late int _weekday;
  final Set<int> _periods = {};
  final List<EmptyRoomItem> _rooms = [];
  int _total = 0;
  int _page = 1;
  String? _error;
  bool _loading = false;
  bool _loadingMore = false;
  bool _searched = false;
  bool _authFailed = false;

  static const _weekdayLabels = ['一', '二', '三', '四', '五', '六', '日'];

  int get _weekMax => widget.session.weekCount;

  @override
  void initState() {
    super.initState();
    _week = widget.session.referenceWeek.clamp(1, _weekMax);
    _weekday = DateTime.now().weekday;
  }

  EmptyRoomQuery _query(int pageNo) => EmptyRoomQuery(
        campusId: _campusId,
        week: _week,
        weekday: _weekday,
        periods: Set<int>.from(_periods),
        page: pageNo,
        pageSize: 30,
      );

  Future<void> _search({required bool reset}) async {
    if (_periods.isEmpty) {
      setState(() => _error = '请至少选择一节课');
      return;
    }
    setState(() {
      if (reset) {
        _loading = true;
        _error = null;
        _authFailed = false;
        _page = 1;
      } else {
        _loadingMore = true;
      }
    });
    final pageNo = reset ? 1 : _page + 1;
    try {
      final result = await widget.session.fetchEmptyRooms(_query(pageNo));
      if (!mounted) return;
      setState(() {
        _searched = true;
        _total = result.total;
        _page = result.page;
        if (reset) {
          _rooms
            ..clear()
            ..addAll(result.items);
        } else {
          _rooms.addAll(result.items);
        }
        _error = null;
        _loading = false;
        _loadingMore = false;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _authFailed = true;
        if (reset) {
          _rooms.clear();
          _total = 0;
        }
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ArgumentError ? e.message.toString() : '查询失败，请稍后重试。';
        if (reset) {
          _rooms.clear();
          _total = 0;
        }
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    final c = CampusTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.primaryFill : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? c.primaryFill : c.outline.withValues(alpha: 0.6),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : c.ink,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final isThisWeek = _week == widget.session.referenceWeek;
    final subtitle = _searched
        ? '共 $_total 间 · 第 $_week 周周${_weekdayLabels[_weekday - 1]}'
        : '按周次 / 星期 / 节次查询';
    final hasMore = _rooms.length < _total;

    return CampusPageChrome(
      title: '空教室',
      subtitle: subtitle,
      onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
      onSignOut: widget.onSignOut,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('校区',
              style: TextStyle(
                  color: c.ink, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final campus in EmptyRoomApi.campuses)
                _filterChip(
                  label: campus.$2,
                  selected: _campusId == campus.$1,
                  onTap: _loading
                      ? null
                      : () => setState(() => _campusId = campus.$1),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('教学周',
              style: TextStyle(
                  color: c.ink, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          Row(
            children: [
              _RoundIconBtn(
                icon: Icons.chevron_left,
                onPressed: _loading || _week <= 1
                    ? null
                    : () => setState(() => _week -= 1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '第 $_week 周',
                  style: TextStyle(
                    color: c.ink,
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                  ),
                ),
              ),
              _RoundIconBtn(
                icon: Icons.chevron_right,
                onPressed: _loading || _week >= _weekMax
                    ? null
                    : () => setState(() => _week += 1),
              ),
              if (isThisWeek) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '本周',
                    style: TextStyle(color: c.badgeFg, fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text('星期',
              style: TextStyle(
                  color: c.ink, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 1; i <= 7; i++) ...[
                  if (i > 1) const SizedBox(width: 8),
                  _filterChip(
                    label: '周${_weekdayLabels[i - 1]}',
                    selected: _weekday == i,
                    onTap: _loading
                        ? null
                        : () => setState(() => _weekday = i),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('节次（可多选）',
              style: TextStyle(
                  color: c.ink, fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var p = 1; p <= 10; p++) ...[
                  if (p > 1) const SizedBox(width: 8),
                  _filterChip(
                    label: '$p节',
                    selected: _periods.contains(p),
                    onTap: _loading
                        ? null
                        : () {
                            setState(() {
                              if (_periods.contains(p)) {
                                _periods.remove(p);
                              } else {
                                _periods.add(p);
                              }
                            });
                          },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : () => _search(reset: true),
            child: _loading
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 8),
                      Text('查询中…'),
                    ],
                  )
                : const Text('查询空教室'),
          ),
          const SizedBox(height: 16),
          if (_error != null && _rooms.isEmpty) ...[
            Text(_error!, style: TextStyle(color: c.muted, fontSize: 14)),
            if (_authFailed && widget.onSignOut != null)
              TextButton(
                onPressed: widget.onSignOut,
                child: Text('重新登录', style: TextStyle(color: c.primary)),
              ),
          ] else if (!_searched && !_loading)
            Text(
              '选择校区、周次、星期和节次后，点「查询空教室」。',
              style: TextStyle(color: c.muted, fontSize: 14),
            )
          else if (!_loading && _rooms.isEmpty && _searched)
            Text('该条件下没有空闲教室',
                style: TextStyle(color: c.muted, fontSize: 14))
          else ...[
            ..._rooms.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CampusSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        () {
                          final meta = [
                            if (item.campus.isNotEmpty) item.campus,
                            if (item.building.isNotEmpty) item.building,
                            if (item.category.isNotEmpty) item.category,
                            if (item.seats != null) '${item.seats}座',
                          ].join(' · ');
                          if (meta.isNotEmpty) return meta;
                          return item.code.isNotEmpty ? item.code : '教室';
                        }(),
                        style: TextStyle(color: c.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (hasMore)
              Center(
                child: TextButton(
                  onPressed:
                      _loadingMore ? null : () => _search(reset: false),
                  child: Text(
                    _loadingMore ? '加载中…' : '加载更多',
                    style: TextStyle(color: c.primary),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  const _RoundIconBtn({required this.icon, this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Material(
      color: c.surfaceLow,
      shape: CircleBorder(
          side: BorderSide(color: c.outline.withValues(alpha: 0.55))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: c.ink),
        ),
      ),
    );
  }
}
