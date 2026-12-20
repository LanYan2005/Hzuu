import 'package:flutter/material.dart';

import 'theme/campus_theme.dart';

/// 对齐原生各服务页顶栏：返回 + 标题/副标题 + 退出。
class CampusPageChrome extends StatelessWidget {
  const CampusPageChrome({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.onSignOut,
    this.trailing,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surfaceLowest,
                border: Border(
                  bottom: BorderSide(color: c.outline.withValues(alpha: 0.55)),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 10),
              child: Row(
                children: [
                  if (onBack != null)
                    IconButton(
                      onPressed: onBack,
                      icon: Icon(Icons.arrow_back, color: c.ink, size: 20),
                    )
                  else
                    const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: c.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  if (trailing != null)
                    trailing!
                  else if (onSignOut != null)
                    TextButton(
                      onPressed: onSignOut,
                      child: Text(
                        '退出',
                        style: TextStyle(
                          color: c.danger,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class CampusSurfaceCard extends StatelessWidget {
  const CampusSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Material(
      color: c.surfaceLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.outline.withValues(alpha: 0.55)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// 鉴权失败时的「重新登录」提示。
class CampusAuthErrorPane extends StatelessWidget {
  const CampusAuthErrorPane({
    super.key,
    required this.message,
    this.onRetry,
    this.onReLogin,
  });

  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onReLogin;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, style: TextStyle(color: c.muted)),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text('重试', style: TextStyle(color: c.primary)),
            ),
          if (onReLogin != null)
            TextButton(
              onPressed: onReLogin,
              child: Text('重新登录', style: TextStyle(color: c.primary)),
            ),
        ],
      ),
    );
  }
}
