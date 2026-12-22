import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import 'privacy_policy_page.dart';
import '../services/api_client.dart';
import '../l10n/app_strings.dart';
import '../models/auth_session.dart';
import '../utils/uz_phone.dart';
import '../widgets/app_sheet.dart';
import '../widgets/top_bar.dart';

const _authBackground = Colors.white;
const _authSurfaceTint = Color(0xFFDBE7FF);
const _authPrimary = Color(0xFF1D4ED8);

/// Telefon va parol bilan bitta forma: raqam ro'yxatda bo'lsa kiradi,
/// bo'lmasa ismini so'rab hisob ochadi. Alohida "ro'yxatdan o'tish" yo'q.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _hidePassword = true;
  late final TapGestureRecognizer _privacyPolicyRecognizer;
  String? _error;
  late final Future<TelegramLoginConfig> _telegramConfig;

  @override
  void initState() {
    super.initState();
    _telegramConfig = ApiClient.telegramLoginConfig();
    _privacyPolicyRecognizer = TapGestureRecognizer()
      ..onTap = _openPrivacyPolicy;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _privacyPolicyRecognizer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppStrings.of(context);
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final phoneDigits = normalizeUzPhoneDigits(_phoneController.text);
    final phone = '+998$phoneDigits';
    final password = _passwordController.text.trim();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      AuthSession session;
      try {
        session = await ApiClient.login(phone: phone, password: password);
      } on ApiException catch (error) {
        if (error.statusCode != 401) rethrow;
        // Server ikki holatni ajratadi: "Oldin ro'yxatdan o'ting" - bu raqamda
        // parolli hisob yo'q; boshqa matn - parol noto'g'ri.
        if (!error.message.startsWith('Oldin ro')) {
          setState(() => _error = strings.t('auth_wrong_password'));
          return;
        }
        final name = await _askNewAccountName(phoneDigits);
        if (name == null || !mounted) return;
        try {
          session = await ApiClient.register(
            phone: phone,
            password: password,
            fullName: name,
          );
        } on ApiException catch (error) {
          if (error.statusCode != 409) rethrow;
          // Raqam bor, lekin paroli yo'q: Telegram, Apple yoki Google orqali ochilgan.
          setState(() => _error = strings.t('auth_use_telegram'));
          return;
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(session);
    } on SocketException {
      if (mounted) setState(() => _error = strings.t('auth_offline'));
    } on TimeoutException {
      if (mounted) setState(() => _error = strings.t('auth_offline'));
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Yangi raqam uchun: ism so'raladi. Bekor qilinsa null, aks holda ism (bo'sh bo'lishi mumkin).
  Future<String?> _askNewAccountName(String phoneDigits) {
    final strings = AppStrings.of(context);
    var name = '';
    return showAppSheet<String>(
      context: context,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.t('auth_new_title'),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '+998 ${formatUzPhoneDigits(phoneDigits)}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            strings.t('auth_new_body'),
            style: TextStyle(fontSize: 15, height: 1.4, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          TextField(
            textCapitalization: TextCapitalization.words,
            // Klaviatura ismni boshqa so'zga "tuzatib" yubormasin.
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.name,
            style: TextStyle(color: AppColors.text),
            decoration: InputDecoration(labelText: strings.t('auth_name')),
            onChanged: (value) => name = value,
            onSubmitted: (value) => Navigator.of(sheetContext).pop(value.trim()),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(name.trim()),
              child: Text(strings.t('auth_create')),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: Text(strings.t('auth_back')),
          ),
        ],
      ),
    );
  }

  void _openPrivacyPolicy() {
    if (Platform.isMacOS) {
      launchUrl(
        Uri.parse('https://topshirdi.uz/privacy'),
        mode: LaunchMode.externalApplication,
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
    );
  }

  Future<void> _openExternal(BuildContext sheetContext, Uri url) async {
    final strings = AppStrings.of(context);
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && mounted && sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
      setState(() => _error = strings.t('telegram_not_opened'));
    }
  }

  /// Bot parol tiklay olmaydigan holat (boshqa raqam, eski server): adminga yozish.
  Uri _adminUrl() {
    final phoneDigits = normalizeUzPhoneDigits(_phoneController.text);
    final phone = phoneDigits.length == 9 ? '+998$phoneDigits' : '';
    final text =
        'Salom, men Topshirdi ilovasida parolimni unutdim. Telefon raqamim: $phone';
    return Uri.parse('https://t.me/Rahmadjonn?text=${Uri.encodeComponent(text)}');
  }

  Future<void> _openForgotPasswordSheet() async {
    final strings = AppStrings.of(context);
    FocusScope.of(context).unfocus();
    await showAppSheet<void>(
      context: context,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _authSurfaceTint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.lock_reset_rounded, color: _authPrimary),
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
                onPressed: () => Navigator.of(sheetContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<TelegramLoginConfig>(
            future: _telegramConfig,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final botUrl = snapshot.data?.passwordResetUrl;
              final textStyle = TextStyle(
                fontSize: 15,
                height: 1.45,
                color: AppColors.text,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (botUrl == null)
                    Text(strings.t('password_reset_help'), style: textStyle)
                  else ...[
                    Text(strings.t('password_reset_bot_help'), style: textStyle),
                    const SizedBox(height: 8),
                    for (var step = 1; step <= 3; step++)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 22,
                              child: Text('$step.', style: textStyle),
                            ),
                            Expanded(
                              child: Text(
                                strings.t('password_reset_step$step'),
                                style: textStyle,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: () => _openExternal(
                        sheetContext,
                        botUrl == null ? _adminUrl() : Uri.parse(botUrl),
                      ),
                      icon: const Icon(Icons.send_rounded),
                      label: Text(
                        strings.t(
                          botUrl == null ? 'write_admin' : 'password_reset_bot_button',
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF229ED9),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  if (botUrl != null) ...[
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => _openExternal(sheetContext, _adminUrl()),
                      child: Text(
                        strings.t('password_reset_other_number'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Scaffold(
      backgroundColor: _authBackground,
      body: Container(
        color: _authBackground,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  2,
                  16,
                  22 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 34,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TopBar(
                        leading: TopBarButton(
                          icon: Icons.arrow_back_rounded,
                          color: AppColors.surfaceTint,
                          iconColor: AppColors.primary,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Center(
                        child: Text(
                          strings.t('auth_title'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _RoundedField(
                              controller: _phoneController,
                              label: strings.t('phone'),
                              hint: '90 123 45 67',
                              icon: Icons.phone_rounded,
                              keyboardType: TextInputType.phone,
                              prefixText: '+998 ',
                              inputFormatters: const [UzPhoneInputFormatter()],
                              textInputAction: TextInputAction.next,
                              validator: (value) =>
                                  normalizeUzPhoneDigits(value ?? '').length == 9
                                  ? null
                                  : strings.t('phone_invalid'),
                            ),
                            const SizedBox(height: 14),
                            _RoundedField(
                              controller: _passwordController,
                              label: strings.t('password'),
                              hint: strings.t('password'),
                              icon: Icons.lock_rounded,
                              obscureText: _hidePassword,
                              textInputAction: TextInputAction.done,
                              suffix: IconButton(
                                onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword,
                                ),
                                icon: Icon(
                                  _hidePassword
                                      ? Icons.visibility_off_rounded
                                      : Icons.visibility_rounded,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().length < 6
                                  ? strings.t('auth_password_min')
                                  : null,
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _loading
                                    ? null
                                    : _openForgotPasswordSheet,
                                child: Text(
                                  strings.t('forgot_password'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.danger.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppColors.danger.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: AppColors.danger,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: FilledButton(
                                onPressed: _loading ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 3,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(strings.t('auth_continue')),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: Text.rich(
                                TextSpan(
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: AppColors.textSoft,
                                  ),
                                  children: [
                                    TextSpan(text: strings.t('tg_terms_a')),
                                    TextSpan(
                                      text: strings.t('tg_terms_link'),
                                      recognizer: _privacyPolicyRecognizer,
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: strings.t('tg_terms_b')),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RoundedField extends StatelessWidget {
  const _RoundedField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.prefixText,
    this.suffix,
    this.textInputAction,
    this.validator,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? prefixText;
  final Widget? suffix;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      validator: validator,
      style: TextStyle(
        fontSize: 16,
        color: AppColors.text,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefixText,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 18, right: 14),
          child: Icon(icon, size: 22, color: AppColors.primary),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        labelStyle: TextStyle(color: AppColors.textMuted),
        hintStyle: TextStyle(color: AppColors.textSoft),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(
            color: AppColors.border.withValues(alpha: 0.8),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(
            color: AppColors.border.withValues(alpha: 0.8),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: AppColors.danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: AppColors.danger, width: 1.4),
        ),
      ),
    );
  }
}
