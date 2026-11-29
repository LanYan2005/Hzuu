import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'campus_theme.dart';

class LoginPage extends StatefulWidget {
  LoginPage({
    super.key,
    required this.onSignIn,
    CampusAuthService? authService,
  }) : authService = authService ?? CampusAuthService();

  final VoidCallback onSignIn;
  final CampusAuthService authService;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _account = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _demoMode = false;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_demoMode) {
      _continueToDemo();
      return;
    }
    FocusScope.of(context).unfocus();
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await widget.authService.signIn(
        account: _account.text,
        password: _password.text,
      );
      if (mounted) widget.onSignIn();
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) setState(() => _errorMessage = '登录服务暂时不可用，请稍后重试。');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _continueToDemo() {
    FocusScope.of(context).unfocus();
    widget.onSignIn();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [const CampusMark(), const DemoPill()],
                  ),
                  SizedBox(height: size.height < 700 ? 40 : 64),
                  const Text(
                    '贺州学院',
                    style: TextStyle(
                      color: CampusColor.muted,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    '今天的课，\n一眼就知道。',
                    style: TextStyle(
                      color: CampusColor.ink,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      height: 1.17,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    '登录后查看个人课表与上课安排',
                    style: TextStyle(color: CampusColor.muted, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _account,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: const InputDecoration(
                      labelText: '学号 / 账号',
                      hintText: '请输入校园账号',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _signIn(),
                    decoration: InputDecoration(
                      labelText: '密码',
                      hintText: '请输入密码',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSubmitting ? null : _signIn,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _demoMode
                                  ? Icons.arrow_forward_rounded
                                  : Icons.lock_outline,
                            ),
                      label: Text(
                        _isSubmitting
                            ? '正在检查认证服务…'
                            : _demoMode
                            ? '进入课表演示'
                            : '使用校园账号登录',
                      ),
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CampusColor.clay,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: CampusColor.ink,
                          fontSize: 12,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: CampusColor.moss,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: CampusColor.pine,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _demoMode
                                ? '演示模式不会登录或查询真实课表，使用虚构示例课程。'
                                : '当前 HAR 的登录票据会跳转到 HTTP 教务系统；完成学校 HTTPS 登录确认后，才能接入个人课表。',
                            style: const TextStyle(
                              color: CampusColor.ink,
                              fontSize: 12,
                              height: 1.55,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setState(() {
                        _demoMode = !_demoMode;
                        _errorMessage = null;
                      }),
                      icon: Icon(
                        _demoMode
                            ? Icons.swap_horiz
                            : Icons.visibility_outlined,
                        size: 17,
                      ),
                      label: Text(_demoMode ? '切换回校园登录' : '先看看演示课表'),
                    ),
                  ),
                  SizedBox(height: size.height < 700 ? 24 : 38),
                  const Center(
                    child: Text(
                      '贺院课表 · 让每一天的安排更清楚',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: CampusColor.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
