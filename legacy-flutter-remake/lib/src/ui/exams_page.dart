import 'package:flutter/material.dart';

import '../api/exam_api.dart';
import '../auth/auth_exception.dart';
import '../model/campus_models.dart';
import '../session/timetable_session.dart';
import 'page_chrome.dart';
import 'theme/campus_theme.dart';

class ExamsPage extends StatefulWidget {
  const ExamsPage({
    super.key,
    required this.session,
    this.onBack,
    this.onSignOut,
  });

  final TimetableSession session;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;

  @override
  State<ExamsPage> createState() => _ExamsPageState();
}

class _ExamsPageState extends State<ExamsPage> {
  ExamPage? _page;
  String? _error;
  bool _loading = true;
  bool _previousYear = false;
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
      final page = await widget.session.fetchExams(previousYear: _previousYear);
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
        _error = '考试安排加载失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final data = _page;
    final subtitle = () {
      if (_loading) return '正在读取…';
      if (data != null && data.fellBack) {
        return '${data.termLabel} · 上学年';
      }
      if (data != null) {
        return data.termLabel.isNotEmpty ? data.termLabel : '本学期';
      }
      return '本学期考试';
    }();
    return CampusPageChrome(
      title: '考试时间',
      subtitle: subtitle,
      onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
      onSignOut: widget.onSignOut,
      child: _buildBody(c),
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
    final page = _page!;
    final now = DateTime.now();
    final upcoming = page.upcoming(now);
    ExamItem? nextExam;
    for (final e in upcoming) {
      if (e.startAt != null) {
        nextExam = e;
        break;
      }
    }
    nextExam ??= upcoming.isNotEmpty ? upcoming.first : null;

    if (page.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _previousYear ? '上学年暂无考试安排' : '本学期暂未发布考试安排',
              style: TextStyle(color: c.muted, fontSize: 15),
            ),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      setState(() => _previousYear = !_previousYear);
                      _load();
                    },
              child: Text(
                _previousYear ? '回到本学期' : '查看上学年安排',
                style: TextStyle(color: c.primary),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          if (nextExam != null) ...[
            _NextExamHero(
              item: nextExam,
              days: ExamApi.daysUntil(nextExam.startAt, now),
            ),
            const SizedBox(height: 14),
          ],
          if (page.batchName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                page.batchName,
                style: TextStyle(
                  color: c.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          if (page.fellBack) ...[
            Text(
              '正在查看上学年考试安排（非本学期）。',
              style: TextStyle(color: c.muted, fontSize: 12),
            ),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      setState(() => _previousYear = false);
                      _load();
                    },
              child: Text('回到本学期', style: TextStyle(color: c.primary)),
            ),
          ] else
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      setState(() => _previousYear = true);
                      _load();
                    },
              child: Text('查看上学年安排', style: TextStyle(color: c.primary)),
            ),
          Text(
            '共 ${page.items.length} 场 · 未考 ${upcoming.length} 场',
            style: TextStyle(color: c.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          ...page.items.map((item) {
            final days = ExamApi.daysUntil(item.startAt, now);
            final (chip, chipBg, chipFg) = switch (days) {
              null => ('待定', c.tileStone, c.onTileStone),
              < 0 => ('已结束', c.tileStone, c.onTileStone),
              0 => ('今天', c.tileAmber, c.onTileAmber),
              1 => ('明天', c.tileAmber, c.onTileAmber),
              _ => ('$days天后', c.badgeBg, c.badgeFg),
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CampusSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.courseName,
                            style: TextStyle(
                              color: c.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            chip,
                            style: TextStyle(color: chipFg, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.rawTime.isNotEmpty ? item.rawTime : '时间待定',
                      style: TextStyle(
                        color: c.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      () {
                        final meta = [
                          if (item.campus.isNotEmpty) item.campus,
                          if (item.place.isNotEmpty) item.place,
                          if (item.examMethod.isNotEmpty) item.examMethod,
                        ].join(' · ');
                        return meta.isEmpty ? '考场待定' : meta;
                      }(),
                      style: TextStyle(color: c.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _NextExamHero extends StatelessWidget {
  const _NextExamHero({required this.item, required this.days});

  final ExamItem item;
  final int? days;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final chip = switch (days) {
      null => '待定',
      < 0 => '已结束',
      0 => '今天',
      1 => '明天',
      _ => '$days 天后',
    };
    final detail = [
      if (item.rawTime.isNotEmpty) item.rawTime,
      if (item.place.isNotEmpty) item.place,
    ].join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.primaryFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '最近一场考试',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  chip,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.courseName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (detail.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.88),
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
