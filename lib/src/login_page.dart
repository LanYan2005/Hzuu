import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show
        TextField,
        InputDecoration,
        InputBorder,
        Material,
        MaterialType,
        Divider;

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
  final _captcha = TextEditingController();
  final _accountFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _captchaFocus = FocusNode();
  final _credentialStore = CredentialStore();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _rememberCredentials = true;
  bool _credentialsReady = false;
  String? _errorMessage;
  final bool _captchaRequired = false;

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
      // Secure storage failures should never block a manual login.
    } finally {
      if (mounted) setState(() => _credentialsReady = true);
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _captcha.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    _captchaFocus.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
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
    final muted = CampusColors.resolve(context, CampusColors.muted);
    final ink = CampusColors.resolve(context, CampusColors.ink);
    final background = CampusColors.resolve(context, CampusColors.background);
    final surface = CampusColors.resolve(context, CampusColors.surface);
    final line = CampusColors.resolve(context, CampusColors.line);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return CupertinoPageScaffold(
      backgroundColor: background,
      child: SafeArea(
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                24,
                constraints.maxHeight < 660 ? 32 : 64,
                24,
                28 + bottomInset,
              ),
              child: CampusContent(
                maxWidth: 420,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 品牌锚点：官方校徽。
                    Center(child: CampusMark(size: 72)),
                    const SizedBox(height: 20),
                    Text(
                      '贺州学院',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ink,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.4,
                      ),
                    ),
                    const SizedBox(height: 28),
                    // 输入区：整块圆角容器，字段间发丝分隔线。
                    Container(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: muted.withValues(alpha: .14),
                          width: 0.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          _FormRow(
                            label: '账号',
                            child: SizedBox(
                              height: 44,
                              child: Center(
                                child: TextField(
                                  controller: _account,
                                  focusNode: _accountFocus,
                                  keyboardType: TextInputType.text,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.username,
                                  ],
                                  decoration: const InputDecoration(
                                    hintText: '学号或校园账号',
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onSubmitted: (_) =>
                                      _passwordFocus.requestFocus(),
                                ),
                              ),
                            ),
                          ),
                          Divider(
                            indent: 16,
                            endIndent: 16,
                            height: 0.5,
                            color: line.withValues(alpha: .6),
                          ),
                          _FormRow(
                            label: '密码',
                            child: SizedBox(
                              height: 44,
                              child: Stack(
                                alignment: AlignmentDirectional.centerEnd,
                                children: [
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 44,
                                    ),
                                    child: Center(
                                      child: TextField(
                                        controller: _password,
                                        focusNode: _passwordFocus,
                                        obscureText: _obscurePassword,
                                        textInputAction: _captchaRequired
                                            ? TextInputAction.next
                                            : TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.password,
                                        ],
                                        enableSuggestions: false,
                                        autocorrect: false,
                                        decoration: const InputDecoration(
                                          hintText: '校园登录密码',
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        onSubmitted: (_) => _captchaRequired
                                            ? _captchaFocus.requestFocus()
                                            : _signIn(),
                                      ),
                                    ),
                                  ),
                                  CupertinoButton(
                                    padding: const EdgeInsets.all(6),
                                    minimumSize: const Size(44, 44),
                                    onPressed: () => setState(
                                      () => _obscurePassword =
                                          !_obscurePassword,
                                    ),
                                    child: Icon(
                                      _obscurePassword
                                          ? CupertinoIcons.eye
                                          : CupertinoIcons.eye_slash,
                                      size: 19,
                                      semanticLabel: _obscurePassword
                                          ? '显示密码'
                                          : '隐藏密码',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_captchaRequired) ...[
                            Divider(
                              indent: 16,
                              endIndent: 16,
                              height: 0.5,
                              color: line.withValues(alpha: .6),
                            ),
                            CupertinoTextFormFieldRow(
                              controller: _captcha,
                              focusNode: _captchaFocus,
                              textInputAction: TextInputAction.done,
                              prefix: const Text('验证码'),
                              placeholder: '学校要求时填写',
                              onFieldSubmitted: (_) => _signIn(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_credentialsReady)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '记住账号密码',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            CupertinoSwitch(
                              value: _rememberCredentials,
                              onChanged: (value) => setState(
                                () => _rememberCredentials = value,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: CupertinoButton.filled(
                        onPressed: _isSubmitting ? null : _signIn,
                        borderRadius: BorderRadius.circular(16),
                        padding: EdgeInsets.zero,
                        child: _isSubmitting
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CupertinoActivityIndicator(
                                    color: CupertinoColors.white,
                                  ),
                                  SizedBox(width: 10),
                                  Text('正在登录并读取课表…'),
                                ],
                              )
                            : const Text(
                                '登录',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      _ErrorBanner(message: _errorMessage!),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      '账号密码仅用于校园登录流程，可选择保存在设备安全存储中。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 统一表单行：标签自然宽度 + 16px 间隙，行高统一 56px，
/// 账号行与密码行视觉高度完全一致、输入起点对齐。
class _FormRow extends StatelessWidget {
  const _FormRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ink = CampusColors.resolve(context, CampusColors.ink);
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Text(label, style: TextStyle(color: ink, fontSize: 15)),
            const SizedBox(width: 16),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: CampusColors.resolve(
        context,
        CampusColors.red,
      ).withValues(alpha: .10),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          CupertinoIcons.exclamationmark_circle_fill,
          color: CampusColors.resolve(context, CampusColors.red),
          size: 19,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: TextStyle(
                color: CampusColors.resolve(context, CampusColors.ink),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
