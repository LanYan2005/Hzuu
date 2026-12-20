import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/auth_exception.dart';
import '../session/timetable_session.dart';
import '../store/credential_store.dart';
import 'theme/campus_theme.dart';
import 'theme_picker_sheet.dart';

/// 对齐 stitch `_5`：品牌头 + 居中表单卡；页脚在键盘弹出时隐藏。
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.session,
    required this.onSignedIn,
  });

  final TimetableSession session;
  final VoidCallback onSignedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _account = TextEditingController();
  final _password = TextEditingController();
  final _accountFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _store = CredentialStore();
  bool _keepLoggedIn = true;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _accountFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final prefs = await _store.readPrefs();
    final saved = await _store.read();
    if (!mounted) return;
    setState(() {
      _keepLoggedIn = prefs.$2;
      if (saved != null) {
        _account.text = saved.$1;
        _password.text = saved.$2;
      }
    });
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _store.savePrefs(
        rememberPassword: true,
        keepLoggedIn: _keepLoggedIn,
      );
      await widget.session.signIn(
        account: _account.text.trim(),
        password: _password.text,
        persistSession: _keepLoggedIn,
      );
      await _store.saveCredentials(
        account: _account.text.trim(),
        password: _password.text,
        rememberPassword: true,
      );
      if (!mounted) return;
      widget.onSignedIn();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '登录失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showForgot() {
    final c = CampusTheme.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surfaceLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: c.outlineVariant),
        ),
        title: Text(
          '密码找回说明',
          style: TextStyle(
            color: c.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          '请联系学校信息中心或使用校园门户绑定手机号重置统一认证密码。',
          style: TextStyle(color: c.muted, fontSize: 14, height: 1.4),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 40),
            ),
            child: const Text('知道了', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: c.background,
      // 键盘弹出时仍压缩内容，但页脚用条件渲染避免「顶在输入法上」。
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: '主题色',
                onPressed: () => showThemePickerSheet(context),
                icon: Icon(Icons.palette_outlined, color: c.muted),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _brandHeader(c),
                          const SizedBox(height: 28),
                          _formCard(c),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (!keyboardOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Text(
                  '贺州学院信息化办公室 · 统一身份认证',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: c.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _brandHeader(CampusPalette c) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.surfaceLowest,
            border: Border.all(color: c.outlineVariant),
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/app_icon.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => ColoredBox(
                color: c.primaryContainer,
                child: Center(
                  child: Text(
                    '贺',
                    style: TextStyle(
                      color: c.onPrimaryContainer,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '贺州学院',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.ink,
            fontSize: 28,
            height: 34 / 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '统一身份认证 · 课表、考务与成绩一站式查询',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: c.muted,
            fontSize: 13,
            height: 18 / 13,
          ),
        ),
      ],
    );
  }

  Widget _formCard(CampusPalette c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: c.surfaceLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: c.ink.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel(c, '学号 / 工号'),
          const SizedBox(height: 6),
          _StitchField(
            controller: _account,
            focusNode: _accountFocus,
            enabled: !_busy,
            hint: '请输入学号',
            icon: Icons.badge_outlined,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'\s')),
            ],
            onSubmitted: (_) => _passwordFocus.requestFocus(),
          ),
          const SizedBox(height: 16),
          _fieldLabel(c, '登录密码'),
          const SizedBox(height: 6),
          _StitchField(
            controller: _password,
            focusNode: _passwordFocus,
            enabled: !_busy,
            hint: '请输入统一认证密码',
            icon: Icons.lock_outline,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _busy ? null : _submit(),
            suffix: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              visualDensity: VisualDensity.compact,
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 22,
                color: c.muted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _checkRow(
                  c: c,
                  value: _keepLoggedIn,
                  label: '保持登录状态',
                  onChanged:
                      _busy ? null : (v) => setState(() => _keepLoggedIn = v),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _showForgot,
                style: TextButton.styleFrom(
                  foregroundColor: c.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('忘记密码？', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: c.onPrimary,
                disabledBackgroundColor: c.primary.withValues(alpha: 0.5),
                shape: const StadiumBorder(),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '登录校园平台',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.1,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward, size: 20),
                      ],
                    ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline, color: c.danger, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: c.ink, fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _fieldLabel(CampusPalette c, String text) {
    return Text(
      text,
      style: TextStyle(
        color: c.ink,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }

  Widget _checkRow({
    required CampusPalette c,
    required bool value,
    required String label,
    required ValueChanged<bool>? onChanged,
  }) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: value,
              onChanged:
                  onChanged == null ? null : (v) => onChanged(v ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: c.outline),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: c.muted, fontSize: 12, height: 16 / 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _StitchField extends StatelessWidget {
  const _StitchField({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final c = CampusTheme.of(context);
    final focused = focusNode.hasFocus;
    final borderColor = focused ? c.primary : c.outlineVariant;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: c.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: focused ? 1.5 : 1),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(icon, size: 22, color: focused ? c.primary : c.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              obscureText: obscureText,
              keyboardType: keyboardType,
              textInputAction: textInputAction,
              inputFormatters: inputFormatters,
              onSubmitted: onSubmitted,
              cursorColor: c.primary,
              style: TextStyle(color: c.ink, fontSize: 14, height: 20 / 14),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                hintText: hint,
                hintStyle: TextStyle(color: c.muted, fontSize: 14),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (suffix != null) suffix! else const SizedBox(width: 12),
        ],
      ),
    );
  }
}
