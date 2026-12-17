import 'package:flutter/cupertino.dart';

import 'campus_home.dart';
import 'campus_theme.dart';
import 'timetable_page.dart';
import 'timetable_data.dart';

/// 保留旧入口，便于外部调用方平滑迁移到新的校园首页。
class SectionsPage extends CampusHome {
  const SectionsPage({
    super.key,
    required super.onOpenTimetable,
    required super.onSignOut,
  });
}

class TimetableSectionPage extends StatelessWidget {
  const TimetableSectionPage({
    super.key,
    required this.repository,
    required this.onBack,
    required this.onSignOut,
  });

  final TimetableRepository repository;
  final VoidCallback onBack;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CampusColors.resolve(context, CampusColors.background),
    child: TimetablePage(
      repository: repository,
      onSignOut: onSignOut,
      onBack: onBack,
    ),
  );
}
