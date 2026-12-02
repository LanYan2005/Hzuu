import 'package:flutter/cupertino.dart';

import 'campus_theme.dart';

class CampusHome extends StatelessWidget {
  const CampusHome({
    super.key,
    required this.onOpenTimetable,
    required this.onSignOut,
  });

  final VoidCallback onOpenTimetable;
  final VoidCallback onSignOut;

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('退出校园账号？'),
        content: const Text('退出后需要重新登录才能查看个人课表。'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('退出登录'),
          ),
        ],
      ),
    );
    if (context.mounted && confirmed == true) onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final blue = CampusColors.resolve(context, CampusColors.blue);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    return CupertinoPageScaffold(
      backgroundColor: CampusColors.resolve(context, CampusColors.background),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('贺州学院'),
        backgroundColor: CampusColors.bar(context),
        automaticallyImplyLeading: false,
      ),
      child: SafeArea(
        child: CampusContent(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            children: [
              const CampusHeading('校园服务'),
              const SizedBox(height: 8),
              Text(
                '查看课表，管理校园账号。',
                style: TextStyle(color: muted, fontSize: 15),
              ),
              const SizedBox(height: 24),
              _GroupLabel('教务'),
              CampusCard(
                child: CupertinoButton(
                  onPressed: onOpenTimetable,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _ServiceIcon(CupertinoIcons.calendar, color: blue),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '教务系统',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '查看每周课程安排',
                              style: TextStyle(fontSize: 14, color: muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: 16,
                        color: muted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _GroupLabel('生活'),
              CampusCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _ServiceIcon(CupertinoIcons.square_grid_2x2, color: muted),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '生活服务',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '暂未开放',
                            style: TextStyle(fontSize: 14, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _GroupLabel('账号'),
              CampusCard(
                child: CupertinoButton(
                  onPressed: () => _confirmSignOut(context),
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Text(
                    '退出登录',
                    style: TextStyle(
                      color: CampusColors.resolve(context, CampusColors.red),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Semantics(
      header: true,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: CampusColors.resolve(context, CampusColors.muted),
        ),
      ),
    ),
  );
}

class _ServiceIcon extends StatelessWidget {
  const _ServiceIcon(this.icon, {required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 23),
    ),
  );
}
