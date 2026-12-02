import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show TextField, InputDecoration, InputBorder, Material, MaterialType;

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
    final blue = CampusColors.resolve(context, CampusColors.blue);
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
                20,
                constraints.maxHeight < 660 ? 28 : 58,
                20,
                28 + bottomInset,
              ),
              child: CampusContent(
                maxWidth: 460,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: blue.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          CupertinoIcons.building_2_fill,
                          color: blue,
                          size: 29,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '贺州学院',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ink,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '使用校园账号，查看你的课程安排。',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 15),
                    ),
                    const SizedBox(height: 30),
                    CupertinoFormSection.insetGrouped(
                      backgroundColor: CupertinoColors.transparent,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      children: [
                        CupertinoFormRow(
                          prefix: const Text('账号'),
                          child: TextField(
                            controller: _account,
                            focusNode: _accountFocus,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            decoration: const InputDecoration(
                              hintText: '学号或校园账号',
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onSubmitted: (_) => _passwordFocus.requestFocus(),
                          ),
                        ),
                        CupertinoFormRow(
                          prefix: const Text('密码'),
                          child: SizedBox(
                            height: 44,
                            child: Stack(
                              alignment: AlignmentDirectional.centerEnd,
                              children: [
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 48,
                                  ),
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
                                CupertinoButton(
                                  padding: const EdgeInsets.all(6),
                                  minimumSize: const Size(44, 44),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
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
                        if (_captchaRequired)
                          CupertinoTextFormFieldRow(
                            controller: _captcha,
                            focusNode: _captchaFocus,
                            textInputAction: TextInputAction.done,
                            prefix: const Text('验证码'),
                            placeholder: '学校要求时填写',
                            onFieldSubmitted: (_) => _signIn(),
                          ),
                      ],
                    ),
                    if (_credentialsReady)
                      CupertinoFormRow(
                        prefix: Text(
                          '记住账号密码',
                          style: TextStyle(color: ink, fontSize: 15),
                        ),
                        child: CupertinoSwitch(
                          value: _rememberCredentials,
                          onChanged: (value) =>
                              setState(() => _rememberCredentials = value),
                        ),
                      ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 52,
                      child: CupertinoButton.filled(
                        onPressed: _isSubmitting ? null : _signIn,
                        borderRadius: BorderRadius.circular(14),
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
                                '使用校园账号登录',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      _ErrorBanner(message: _errorMessage!),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      '账号密码仅用于校园登录流程，可选择保存在设备安全存储中。',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 12, height: 1.4),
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
