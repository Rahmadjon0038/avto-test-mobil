import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/social_auth_config.dart';
import '../l10n/app_strings.dart';
import '../models/auth_session.dart';
import '../services/api_client.dart';
import '../utils/uz_phone.dart';
import '../widgets/top_bar.dart';
import 'language_selection_page.dart';
import 'privacy_policy_page.dart';

/// Ilova ochilishidagi kirish ekrani (oldingi guest/landing sahifa o'rniga):
///  * telefon raqam -> Telegramning rasmiy tasdiqlash xabari orqali kod -> kirish;
///  * "Telegram orqali kirish" (Telegram ilovasida tasdiqlash);
///  * pastda "Boshqa usul bilan kirish" — oddiy login/ro'yxatdan o'tish.
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({
    super.key,
    required this.onAuthenticated,
    required this.onOtherMethod,
    required this.onLanguageChanged,
    this.onClose,
  });

  final ValueChanged<AuthSession> onAuthenticated;
  final VoidCallback onOtherMethod;
  final ValueChanged<String> onLanguageChanged;

  /// Sahifa ixtiyoriy ochilganda orqaga qaytish tugmasi.
  final VoidCallback? onClose;

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen>
    with WidgetsBindingObserver {
  static const _primary = Color(0xFF1D4ED8);
  static const _telegramBlue = Color(0xFF229ED9);
  static const _text = Color(0xFF0B1220);
  static const _muted = Color(0xFF334155);
  static const _border = Color(0xFFB6C2D9);
  static const _danger = Color(0xFFD92D20);

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocus = FocusNode();

  TelegramLoginConfig _config = const TelegramLoginConfig();
  bool _configLoaded = false;
  bool _codeStep = false;
  bool _busy = false;
  String? _error;
  int _resendIn = 0;
  Timer? _resendTimer;

  // "Telegram orqali kirish" holati
  String? _tgState;
  bool _tgViaBot = false;
  Timer? _pollTimer;
  DateTime? _pollDeadline;
  bool _pollInFlight = false;

  String get _fullPhone =>
      '+998${normalizeUzPhoneDigits(_phoneController.text)}';
  bool get _phoneValid =>
      normalizeUzPhoneDigits(_phoneController.text).length == 9;
  bool get _waitingTelegram => _tgState != null;
  bool get _showGoogle => Platform.isAndroid;
  bool get _showApple => Platform.isIOS;
  bool get _showPlatformSignIn => _showGoogle || _showApple;

  static Future<void>? _googleInitialization;

  Future<void> _ensureGoogleInitialized() {
    return _googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId: googleServerClientId,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _configRequest = _loadConfig();
  }

  late final Future<void> _configRequest;

  static const _configCacheKey = 'telegram_login_config';

  // Oxirgi bilingan sozlamani darrov ko'rsatamiz (sekin internetda tugma kechikmasin), keyin serverdan yangilaymiz.
  Future<void> _loadConfig() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_configCacheKey);
      if (cached != null && mounted && !_configLoaded) {
        setState(() {
          _config = TelegramLoginConfig.fromJson(
            Map<String, dynamic>.from(jsonDecode(cached) as Map),
          );
          _configLoaded = true;
        });
      }
    } catch (_) {}
    final fresh = await ApiClient.telegramLoginConfig();
    if (!mounted) return;
    setState(() {
      _config = fresh;
      _configLoaded = true;
    });
    try {
      // Tarmoq xatosida bo'sh sozlama qaytadi: u bilan eski yaxshi sozlamani o'chirib yubormaymiz.
      if (fresh.any) {
        await prefs?.setString(_configCacheKey, jsonEncode(fresh.toJson()));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resendTimer?.cancel();
    _pollTimer?.cancel();
    _termsRecognizer.dispose();
    _phoneController.dispose();
    _codeController.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Telegramdan ilovaga qaytganda natijani darrov so'raymiz.
    if (state == AppLifecycleState.resumed && _waitingTelegram) _pollOnce();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendIn = 45);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _resendIn = (_resendIn - 1).clamp(0, 45));
      if (_resendIn == 0) timer.cancel();
    });
  }

  String _errorText(Object error) {
    if (error is ApiException) return error.message;
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }

  Future<void> _requestCode() async {
    final strings = AppStrings.of(context);
    if (!_phoneValid) {
      setState(() => _error = strings.t('phone_invalid'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ApiClient.telegramRequestCode(_fullPhone);
      if (!mounted) return;
      setState(() {
        _codeStep = true;
        _codeController.clear();
      });
      _startResendCountdown();
      _codeFocus.requestFocus();
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    final strings = AppStrings.of(context);
    final code = _codeController.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      setState(() => _error = strings.t('tg_code_len'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await ApiClient.telegramVerifyCode(
        phone: _fullPhone,
        code: code,
      );
      if (!mounted) return;
      widget.onAuthenticated(session);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loginWithTelegram() async {
    final strings = AppStrings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Sekin internetda tugma sozlamadan oldin bosilishi mumkin.
      if (!_configLoaded) await _configRequest;
      final start = await ApiClient.telegramStartLogin(
        viaBot: _config.botEnabled,
      );
      final opened = await launchUrl(
        Uri.parse(start.authUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!opened) {
        setState(() => _error = strings.t('tg_open_failed'));
        return;
      }
      setState(() {
        _tgState = start.state;
        _tgViaBot = start.viaBot;
      });
      _pollDeadline = DateTime.now().add(const Duration(minutes: 5));
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => _pollOnce(),
      );
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Google tasdiqlash tokeni olinmadi');
      }
      final session = await ApiClient.googleLogin(idToken: idToken);
      if (!mounted) return;
      widget.onAuthenticated(session);
    } catch (error) {
      final message = _errorText(error);
      if (mounted && !message.toLowerCase().contains('cancel')) {
        setState(() => _error = message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loginWithApple() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final identityToken = credential.identityToken;
      if (identityToken == null || identityToken.isEmpty) {
        throw Exception('Apple tasdiqlash tokeni olinmadi');
      }
      final fullName = [credential.givenName, credential.familyName]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .join(' ');
      final session = await ApiClient.appleLogin(
        identityToken: identityToken,
        fullName: fullName,
        email: credential.email,
      );
      if (!mounted) return;
      widget.onAuthenticated(session);
    } on SignInWithAppleAuthorizationException catch (error) {
      if (mounted && error.code != AuthorizationErrorCode.canceled) {
        setState(() => _error = error.message);
      }
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pollOnce() async {
    final state = _tgState;
    if (state == null || _pollInFlight) return;
    if (_pollDeadline != null && DateTime.now().isAfter(_pollDeadline!)) {
      _cancelTelegram();
      return;
    }
    _pollInFlight = true;
    try {
      final session = await ApiClient.telegramLoginStatus(state);
      if (!mounted || _tgState != state) return;
      if (session != null) {
        _pollTimer?.cancel();
        widget.onAuthenticated(session);
      }
    } on ApiException catch (error) {
      // 410: havola eskirgan, bekor qilingan yoki ruxsat berilmagan.
      if (error.statusCode == 410 ||
          error.statusCode == 403 ||
          error.statusCode == 400) {
        if (mounted) {
          _cancelTelegram();
          setState(() => _error = error.message);
        }
      }
    } catch (_) {
      // Tarmoq vaqtincha yo'q: keyingi urinishda qayta so'raymiz.
    } finally {
      _pollInFlight = false;
    }
  }

  void _cancelTelegram() {
    _pollTimer?.cancel();
    if (mounted) setState(() => _tgState = null);
  }

  void _openLanguageSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Theme(
        data: ThemeData.light(useMaterial3: true),
        child: LanguageSelectionPage(
          compact: true,
          onSelected: (code) {
            Navigator.of(sheetContext).pop();
            widget.onLanguageChanged(code);
          },
        ),
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    String? hint,
    String? prefix,
    required IconData icon,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      prefixIcon: Icon(icon, color: _primary),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: border(_border),
      focusedBorder: border(_primary, 1.6),
      border: border(_border),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final telegramAvailable = _config.any;
    // Telegram (bot) yoqilgan bo'lsa yangi bosh sahifa dizayni; telefon+kod formasi kerak bo'lsa avvalgi ko'rinish.
    if (!_configLoaded || (_config.telegramButton && !_config.showCodeForm)) {
      return _buildModern(strings);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TopBar(
                backgroundColor: Colors.white,
                borderColor: _border,
                shadowColor: const Color(0x14000000),
                brandColor: _primary,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _openLanguageSheet,
                      icon: const Icon(
                        Icons.language_rounded,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    if (widget.onClose != null)
                      IconButton(
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close_rounded, color: _muted),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                strings.t('tg_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _text,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                telegramAvailable
                    ? strings.t('tg_subtitle')
                    : strings.t('tg_unavailable'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: _muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              if (_showPlatformSignIn) ...[
                _buildPlatformSignInButton(),
                const SizedBox(height: 18),
                _buildDivider(strings),
              ],
              if (_waitingTelegram)
                _buildWaitingCard(strings)
              else ...[
                if (_config.showCodeForm) _buildCodeForm(strings),
                if (_config.telegramButton) ...[
                  if (_config.showCodeForm) _buildDivider(strings),
                  _buildTelegramButton(strings),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: _danger,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              TextButton(
                onPressed: _busy ? null : widget.onOtherMethod,
                child: Text(
                  strings.t('tg_other_method'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Yangi bosh sahifa dizayni (Telegram orqali kirish asosiy) -----------------------------------
  static const _navy = Color(0xFF1B2547);
  static const _titleBlue = Color(0xFF3F5FE0);

  late final TapGestureRecognizer _termsRecognizer = TapGestureRecognizer()
    ..onTap = _openPrivacyPolicy;

  void _openPrivacyPolicy() {
    if (Platform.isMacOS) {
      launchUrl(
        Uri.parse('https://topshirdi.uz/privacy'),
        mode: LaunchMode.externalApplication,
      );
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()));
  }

  String get _languageLabel {
    switch (AppLanguageStore.currentCode) {
      case AppLanguageStore.uzCyrl:
        return 'ЎЗ';
      case 'ru':
        return 'RU';
      default:
        return 'UZ';
    }
  }

  Widget _buildModern(AppStrings strings) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF4FF), Color(0xFFF9FBFF), Colors.white],
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.95, -0.95),
              radius: 0.9,
              colors: [Color(0x40A9C0FF), Color(0x00A9C0FF)],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 28,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildModernHeader(strings),
                        const Spacer(),
                        const SizedBox(height: 24),
                        // Telegram asosiy usul: birinchi turadi va darhol ko'rinadi.
                        if (_waitingTelegram)
                          _buildWaitingCard(strings)
                        else ...[
                          _buildModernTelegramButton(strings),
                          if (_showPlatformSignIn) ...[
                            const SizedBox(height: 12),
                            _buildPlatformSignInButton(),
                          ],
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _danger,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  color: Color(0xFFDDE3F0),
                                  height: 1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  strings.t('tg_or'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF8A93A8),
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  color: Color(0xFFDDE3F0),
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildModernOtherMethod(strings),
                        const Spacer(),
                        const SizedBox(height: 16),
                        Text.rich(
                          TextSpan(
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF8A93A8),
                              height: 1.4,
                            ),
                            children: [
                              TextSpan(text: strings.t('tg_terms_a')),
                              TextSpan(
                                text: strings.t('tg_terms_link'),
                                recognizer: _termsRecognizer,
                                style: const TextStyle(
                                  color: _titleBlue,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(text: strings.t('tg_terms_b')),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader(AppStrings strings) {
    return Row(
      children: [
        if (widget.onClose != null)
          IconButton(
            onPressed: widget.onClose,
            icon: const Icon(Icons.arrow_back_rounded, color: _navy),
          ),
        // Logotip asl holida (assets/logo.png) qoladi.
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F3B54D4),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Image.asset('assets/logo.png', fit: BoxFit.contain),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Topshirdi',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              fontStyle: FontStyle.italic,
              letterSpacing: -0.3,
              color: _titleBlue,
            ),
          ),
        ),
        InkWell(
          onTap: _openLanguageSheet,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x143B54D4),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.language_rounded, size: 19, color: _navy),
                const SizedBox(width: 7),
                Text(
                  _languageLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: Color(0xFF7A829C),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernTelegramButton(AppStrings strings) {
    return Opacity(
      opacity: _busy ? 0.7 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x553B54D4),
              blurRadius: 20,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [Color(0xFF5B86F5), Color(0xFF3F5FE3)],
              ),
            ),
            child: InkWell(
              onTap: _busy ? null : _loginWithTelegram,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.send_outlined,
                    size: 22,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    strings.t('tg_login_telegram'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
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

  Widget _buildPlatformSignInButton() {
    final isApple = _showApple;
    final foreground = isApple ? Colors.white : const Color(0xFF202124);
    return SizedBox(
      height: 56,
      child: OutlinedButton(
        onPressed: _busy
            ? null
            : isApple
            ? _loginWithApple
            : _loginWithGoogle,
        style: OutlinedButton.styleFrom(
          backgroundColor: isApple ? Colors.black : Colors.white,
          foregroundColor: foreground,
          disabledBackgroundColor: isApple
              ? Colors.black.withValues(alpha: 0.65)
              : Colors.white,
          side: BorderSide(
            color: isApple ? Colors.black : const Color(0xFFDADCE0),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_busy)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: foreground,
                ),
              )
            else if (isApple)
              Icon(Icons.apple, size: 25, color: foreground)
            else
              const _GoogleMark(),
            const SizedBox(width: 11),
            Text(
              isApple ? 'Sign in with Apple' : 'Google orqali kirish',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernOtherMethod(AppStrings strings) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _busy ? null : widget.onOtherMethod,
        borderRadius: BorderRadius.circular(30),
        child: Ink(
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFE1E7F3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.mail_outline_rounded, size: 20, color: _navy),
              const SizedBox(width: 10),
              Text(
                strings.t('tg_other_method'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCodeForm(AppStrings strings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phoneController,
          enabled: !_codeStep && !_busy,
          keyboardType: TextInputType.phone,
          inputFormatters: const [UzPhoneInputFormatter()],
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          decoration: _decoration(
            label: strings.t('phone'),
            hint: '90 123 45 67',
            prefix: '+998 ',
            icon: Icons.phone_rounded,
          ),
          onSubmitted: (_) {
            if (!_codeStep) _requestCode();
          },
        ),
        const SizedBox(height: 14),
        if (!_codeStep)
          _primaryButton(
            label: strings.t('tg_get_code'),
            onPressed: _busy ? null : _requestCode,
          )
        else ...[
          TextField(
            controller: _codeController,
            focusNode: _codeFocus,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.done,
            style: const TextStyle(
              fontSize: 22,
              letterSpacing: 8,
              fontWeight: FontWeight.w700,
            ),
            decoration: _decoration(
              label: strings.t('tg_code_label'),
              icon: Icons.lock_rounded,
            ).copyWith(counterText: ''),
            onChanged: (value) {
              if (value.length == 6 && !_busy) _verifyCode();
            },
            onSubmitted: (_) => _verifyCode(),
          ),
          const SizedBox(height: 8),
          Text(
            strings.t('tg_code_sent'),
            style: const TextStyle(fontSize: 13, color: _muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          _primaryButton(
            label: strings.t('login'),
            onPressed: _busy ? null : _verifyCode,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _codeStep = false;
                        _error = null;
                        _resendTimer?.cancel();
                      }),
                child: Text(strings.t('tg_change_phone')),
              ),
              TextButton(
                onPressed: (_busy || _resendIn > 0) ? null : _requestCode,
                child: Text(
                  _resendIn > 0
                      ? '${strings.t('tg_resend')} ($_resendIn)'
                      : strings.t('tg_resend'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDivider(AppStrings strings) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          const Expanded(child: Divider(color: _border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              strings.t('tg_or'),
              style: const TextStyle(color: _muted),
            ),
          ),
          const Expanded(child: Divider(color: _border)),
        ],
      ),
    );
  }

  Widget _buildTelegramButton(AppStrings strings) {
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: _telegramBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: _busy ? null : _loginWithTelegram,
        icon: const Icon(Icons.send_rounded, size: 20),
        label: Text(
          strings.t('tg_login_telegram'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildWaitingCard(AppStrings strings) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          const SizedBox(height: 4),
          const SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _telegramBlue,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            strings.t('tg_waiting'),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            strings.t(_tgViaBot ? 'tg_waiting_hint_bot' : 'tg_waiting_hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: _muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _telegramBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _busy ? null : _loginWithTelegram,
              child: Text(
                strings.t('tg_reopen'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _cancelTelegram,
            child: Text(strings.t('tg_cancel')),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 54,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: onPressed,
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontSize: 16,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
