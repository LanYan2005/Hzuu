import 'package:flutter/material.dart';

import '../auth/auth_exception.dart';
import '../model/campus_models.dart';
import '../session/timetable_session.dart';
import 'page_chrome.dart';
import 'theme/campus_theme.dart';

class GradesPage extends StatefulWidget {
  const GradesPage({
    super.key,
    required this.session,
    this.onBack,
    this.onSignOut,
  });

  final TimetableSession session;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;

  @override
  State<GradesPage> createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> {
  GradePage? _page;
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
      final page = await widget.session.fetchGrades(previousYear: _previousYear);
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
        _error = '成绩加载失败，请稍后重试。';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return CampusPageChrome(
      title: '考试成绩',
      subtitle: _page?.termLabel ?? widget.session.termLabel,
      onBack: onBackOrPop,
      onSignOut: widget.onSignOut,
      child: _buildBody(c),
    );
  }

  VoidCallback? get onBackOrPop =>
      widget.onBack ?? () => Navigator.of(context).maybePop();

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
    final avg = page.averageScore;
    final gpa = page.averageGpa;
    final credits = page.totalCredits;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.primaryFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _SummaryCell(label: '平均绩点', value: gpa?.toStringAsFixed(2) ?? '—'),
                _SummaryCell(label: '加权均分', value: avg?.toStringAsFixed(1) ?? '—'),
                _SummaryCell(
                  label: '已获学分',
                  value: credits == null
                      ? '${page.scored.length}'
                      : (credits == credits.roundToDouble()
                          ? '${credits.toInt()}'
                          : credits.toStringAsFixed(1)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _loading
                ? null
                : () {
                    setState(() => _previousYear = !_previousYear);
                    _load();
                  },
            child: Text(
              _previousYear ? '回到本学期' : '查看上学年成绩',
              style: TextStyle(color: c.primary),
            ),
          ),
          if (_previousYear || page.fellBack)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '正在查看上学年成绩（非本学期）。',
                style: TextStyle(color: c.muted, fontSize: 12),
              ),
            ),
          if (page.items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(child: Text('本学期暂无成绩', style: TextStyle(color: c.muted))),
            )
          else
            ...page.items.map((item) {
              final scoreColor = item.voided
                  ? c.muted
                  : ((item.scoreValue ?? 0) >= 90
                      ? c.primary
                      : ((item.scoreValue ?? 0) >= 60 ? c.ink : c.danger));
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CampusSurfaceCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.courseName,
                              style: TextStyle(
                                color: c.ink,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (item.courseNature.isNotEmpty) item.courseNature,
                                if (item.examType.isNotEmpty) item.examType,
                                if (item.credit != null) '${item.credit}学分',
                              ].join(' · '),
                              style: TextStyle(color: c.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            item.scoreText,
                            style: TextStyle(
                              color: scoreColor,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (item.gpa != null)
                            Text(
                              '绩点 ${item.gpa}',
                              style: TextStyle(color: c.muted, fontSize: 11),
                            ),
                        ],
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

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

