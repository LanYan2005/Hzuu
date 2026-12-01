import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'campus_theme.dart';
import 'credential_store.dart';

class LoginPage extends StatefulWidget {
  LoginPage({
    super.key,
    required this.onSignIn,
    CampusAuthService? authService,
    required this.accountSignIn,
  }) : authService = authService ?? CampusAuthService();

  final VoidCallback onSignIn;
  final Future<void> Function({
    required String account,
    required String password,
    String captcha,
  })
  accountSignIn;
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
  final _captcha = TextEditingController();
  final bool _captchaRequired = false;
  final _credentialStore = CredentialStore();
  bool _rememberCredentials = true;
  bool _credentialsReady = false;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    try {
      final saved = await _credentialStore.read();
      if (!mounted) return;
      if (saved != null) {
        _account.text = saved.$1;
        _password.text = saved.$2;
      }
    } catch (_) {
      // Keep the login form usable if platform secure storage is unavailable.
    } finally {
      if (mounted) setState(() => _credentialsReady = true);
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _captcha.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      if (_rememberCredentials) {
        await _credentialStore.save(
          account: _account.text.trim(),
          password: _password.text,
        );
      } else {
        await _credentialStore.clear();
      }
      await widget.accountSignIn(
        account: _account.text,
        password: _password.text,
        captcha: _captcha.text,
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      body: GlassBackdrop(child: SafeArea(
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
                    '校园生活，\n一处收纳。',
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
                    '校园生活与日常安排，尽在一处。',
                    style: TextStyle(color: CampusColor.muted, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  GlassPanel(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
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
                  if (_credentialsReady)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: CheckboxListTile(
                        value: _rememberCredentials,
                        onChanged: (value) => setState(() {
                          _rememberCredentials = value ?? false;
                        }),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text('记住账号密码'),
                        subtitle: const Text('仅保存在此设备的安全存储中'),
                      ),
                    ),
                  if (_captchaRequired)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: TextField(
                        controller: _captcha,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: '验证码',
                          hintText: '请输入学校要求的验证码',
                          prefixIcon: Icon(Icons.verified_user_outlined),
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
                          : const Icon(Icons.lock_outline),
                      label: Text(
                        _isSubmitting
                            ? '正在登录并读取课表…'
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
                      ],
                    ),
                  ),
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
                            '登录校园账号，开启校园生活的综合收纳与管理入口。',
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
                  SizedBox(height: size.height < 700 ? 24 : 38),
                  const Center(
                    child: Text(
                      '贺州学院 · 校园生活的综合收纳与管理入口',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: CampusColor.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      )),
    );
  }
}
