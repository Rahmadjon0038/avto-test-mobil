import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../l10n/app_strings.dart';
import '../models/auth_session.dart';
import '../services/api_client.dart';

enum _Step { intro, waiting, password }

/// "Parolni unutdingizmi?": raqam Telegram botda tasdiqlanadi, keyin yangi parol shu yerda
/// qo'yiladi. Muvaffaqiyatli bo'lsa oyna sessiya bilan yopiladi.
class PasswordResetSheet extends StatefulWidget {
  const PasswordResetSheet({
    super.key,
    required this.config,
    required this.adminUrl,
  });

  final Future<TelegramLoginConfig> config;

  /// Bot yordam bera olmaydigan holat uchun (boshqa raqam, eski server).
  final Uri adminUrl;

  @override
  State<PasswordResetSheet> createState() => _PasswordResetSheetState();
}

class _PasswordResetSheetState extends State<PasswordResetSheet>
    with WidgetsBindingObserver {
  static const _telegramBlue = Color(0xFF229ED9);

  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  _Step _step = _Step.intro;
  bool? _botEnabled;
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  String? _state;
  String? _authUrl;
  String _phone = '';
  Timer? _pollTimer;
  bool _pollInFlight = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.config.then((config) {
      if (mounted) setState(() => _botEnabled = config.passwordResetEnabled);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Telegramdan qaytganda natijani darrov so'raymiz.
    if (state == AppLifecycleState.resumed) _poll();
  }

  String _errorText(Object error) {
    if (error is ApiException) return error.message;
    return AppStrings.of(context).t('auth_offline');
  }

  Future<void> _openUrl(Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      setState(() => _error = AppStrings.of(context).t('telegram_not_opened'));
    }
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final start = await ApiClient.passwordResetStart();
      if (!mounted) return;
      setState(() {
        _state = start.state;
        _authUrl = start.authUrl;
        _step = _Step.waiting;
      });
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
      await _openUrl(Uri.parse(start.authUrl));
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _restart([String? error]) {
    _pollTimer?.cancel();
    setState(() {
      _state = null;
      _step = _Step.intro;
      _error = error;
    });
  }

  Future<void> _poll() async {
    final state = _state;
    if (state == null || _step != _Step.waiting || _pollInFlight) return;
    _pollInFlight = true;
    try {
      final phone = await ApiClient.passwordResetStatus(state);
      if (!mounted || _state != state || phone == null) return;
      _pollTimer?.cancel();
      setState(() {
        _phone = phone;
        _step = _Step.password;
        _error = null;
      });
    } on ApiException catch (error) {
      // 410: so'rov eskirgan yoki bot raqamni qabul qilmadi.
      if (mounted && error.statusCode == 410) _restart(error.message);
    } catch (_) {
      // Tarmoq vaqtincha yo'q: keyingi urinishda qayta so'raymiz.
    } finally {
      _pollInFlight = false;
    }
  }

  Future<void> _save() async {
    final state = _state;
    if (_busy || state == null) return;
    final strings = AppStrings.of(context);
    final password = _passwordController.text.trim();
    if (password.length < 6) {
      setState(() => _error = strings.t('password_min_length'));
      return;
    }
    if (password != _confirmController.text.trim()) {
      setState(() => _error = strings.t('password_mismatch'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await ApiClient.passwordResetComplete(
        state: state,
        password: password,
      );
      if (!mounted) return;
      Navigator.of(context).pop<AuthSession>(session);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 410) {
        _restart(error.message);
      } else {
        setState(() => _error = error.message);
      }
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final verified = _step == _Step.password;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: verified
                    ? const Color(0xFFDCFCE7)
                    : AppColors.surfaceTint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                verified ? Icons.check_rounded : Icons.lock_reset_rounded,
                color: verified ? const Color(0xFF16A34A) : AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                strings.t('password_reset_title'),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        if (_botEnabled == true) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _Step.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= _step.index
                          ? AppColors.primary
                          : AppColors.border.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 18),
        if (_botEnabled == null)
          const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_botEnabled == false)
          ..._adminContent(strings)
        else
          ...switch (_step) {
            _Step.intro => _introContent(strings),
            _Step.waiting => _waitingContent(strings),
            _Step.password => _passwordContent(strings),
          },
      ],
    );
  }

  TextStyle get _bodyStyle =>
      TextStyle(fontSize: 15, height: 1.45, color: AppColors.text);

  Widget _button({
    required String label,
    required VoidCallback onPressed,
    IconData? icon,
    Color? color,
  }) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: _busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color ?? AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _errorContent() => [
    if (_error != null) ...[
      Text(
        _error!,
        style: TextStyle(
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: AppColors.danger,
        ),
      ),
      const SizedBox(height: 12),
    ],
  ];

  Widget _adminLink(AppStrings strings) => TextButton(
    onPressed: () => _openUrl(widget.adminUrl),
    child: Text(
      strings.t('password_reset_other_number'),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 13),
    ),
  );

  List<Widget> _adminContent(AppStrings strings) => [
    Text(strings.t('password_reset_help'), style: _bodyStyle),
    const SizedBox(height: 18),
    ..._errorContent(),
    _button(
      label: strings.t('write_admin'),
      icon: Icons.send_rounded,
      color: _telegramBlue,
      onPressed: () => _openUrl(widget.adminUrl),
    ),
  ];

  List<Widget> _introContent(AppStrings strings) => [
    Text(strings.t('password_reset_intro'), style: _bodyStyle),
    const SizedBox(height: 18),
    ..._errorContent(),
    _button(
      label: strings.t('password_reset_verify'),
      icon: Icons.send_rounded,
      color: _telegramBlue,
      onPressed: _start,
    ),
    const SizedBox(height: 4),
    _adminLink(strings),
  ];

  List<Widget> _waitingContent(AppStrings strings) => [
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            strings.t('password_reset_waiting'),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    ),
    const SizedBox(height: 10),
    Text(
      strings.t('password_reset_waiting_hint'),
      textAlign: TextAlign.center,
      style: _bodyStyle.copyWith(color: AppColors.textMuted),
    ),
    const SizedBox(height: 18),
    ..._errorContent(),
    _button(
      label: strings.t('tg_reopen'),
      icon: Icons.send_rounded,
      color: _telegramBlue,
      onPressed: () => _openUrl(Uri.parse(_authUrl!)),
    ),
    const SizedBox(height: 4),
    TextButton(onPressed: _restart, child: Text(strings.t('tg_cancel'))),
  ];

  Widget _passwordField(
    TextEditingController controller,
    String label, {
    required TextInputAction action,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextField(
      controller: controller,
      obscureText: _obscure,
      textInputAction: action,
      onSubmitted: action == TextInputAction.done ? (_) => _save() : null,
      style: TextStyle(fontSize: 16, color: AppColors.text),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(Icons.lock_rounded, color: AppColors.primary),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.surface,
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.primary, 1.6),
        border: border(AppColors.border),
      ),
    );
  }

  List<Widget> _passwordContent(AppStrings strings) => [
    Text(
      strings.t('password_reset_verified'),
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.text,
      ),
    ),
    const SizedBox(height: 4),
    Text(_phone, style: _bodyStyle.copyWith(color: AppColors.textMuted)),
    const SizedBox(height: 14),
    _passwordField(
      _passwordController,
      strings.t('password_new_label'),
      action: TextInputAction.next,
      suffix: IconButton(
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(
          _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          color: AppColors.textMuted,
        ),
      ),
    ),
    const SizedBox(height: 12),
    _passwordField(
      _confirmController,
      strings.t('password_confirm_label'),
      action: TextInputAction.done,
    ),
    const SizedBox(height: 14),
    ..._errorContent(),
    _button(label: strings.t('password_reset_save'), onPressed: _save),
  ];
}
