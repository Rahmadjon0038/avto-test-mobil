import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../models/auth_session.dart';
import '../models/app_bootstrap.dart';
import '../services/api_client.dart';
import '../l10n/app_strings.dart';
import 'privacy_policy_page.dart';
import 'custom_tests_page.dart';
import 'answers_page.dart';
import 'exam_page.dart';
import 'mistakes_page.dart';
import 'tickets_page.dart';
import 'topics_page.dart';
import 'marathon_page.dart';
import 'videos_page.dart';
import '../widgets/intro.dart';
import '../widgets/app_sheet.dart';
import '../widgets/language_flag.dart';
import '../widgets/top_bar.dart';
import '../widgets/social_links.dart';
import '../widgets/ui_scale.dart';
import 'theory/centers_page.dart';
import 'theory/cheatsheets_page.dart';
import 'theory/fines_page.dart';
import 'theory/road_signs_page.dart';
import 'theory/rules_page.dart';
import 'theory/theory_common.dart';
import '../widgets/sheet_insets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.onLogout,
    required this.onLogin,
    required this.onSessionUpdated,
    required this.onChangePassword,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLanguageChanged,
    this.showVideoLessons = true,
    this.socialLinks = SocialLink.defaults,
  });

  final AuthSession session;
  final VoidCallback onLogout;
  final VoidCallback onLogin;
  final ValueChanged<AuthSession> onSessionUpdated;
  final VoidCallback onChangePassword;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<String> onLanguageChanged;
  final bool showVideoLessons;
  final List<SocialLink> socialLinks;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: AppColors.isDarkMode
                ? [
                    const Color(0xFF0E1626),
                    AppColors.background,
                    const Color(0xFF111A2D),
                  ]
                : [
                    const Color(0xFFF7F9FF),
                    AppColors.background,
                    const Color(0xFFF7F8FC),
                  ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                IntroReveal(
                  order: 0,
                  rise: 0,
                  child: TopBar(
                  brandKey: Intro.logoKey,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LanguageFlagButton(onTap: () => _openLanguageSheet(context)),
                      const SizedBox(width: 8),
                      // Test sahifalaridagi sozlama tugmasi bilan bir xil ko'rinish.
                      Semantics(
                        button: true,
                        label: strings.t('settings'),
                        child: Material(
                          color: AppColors.surfaceSoft,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => _openSettingsSheet(context),
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 34,
                              height: 34,
                              child: Icon(
                                Icons.settings_outlined,
                                size: 22,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Kirish ixtiyoriy: mehmonga "Kirish", akkaunti borga profil.
                      if (session.isGuest)
                        SizedBox(
                          height: 32,
                          child: FilledButton.icon(
                            onPressed: onLogin,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.login_rounded, size: 16),
                            label: Text(
                              strings.t('login'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        )
                      else
                      Container(
                        width: 42,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: InkWell(
                          onTap: () => _openProfileSheet(context),
                          borderRadius: BorderRadius.circular(14),
                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 22,
                            color: Colors.white,
                            semanticLabel: AppStrings.of(context).t('profile'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 12),
                if (showVideoLessons) ...[
                IntroReveal(
                  order: 1,
                  child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF8E6BFF), Color(0xFF5B8CFF)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1E5B8CFF),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.t('videos'),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                              Text(
                              strings.t('videos_subtitle'),
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 46,
                              width: 146,
                              child: FilledButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => VideosPage(
                                      session: session,
                                      onSessionUpdated: onSessionUpdated,
                                    ),
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  elevation: 0,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      strings.t('hero_cta'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1F4FD0),
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    CircleAvatar(
                                      radius: 13,
                                      backgroundColor: Colors.white,
                                      child: Icon(
                                        Icons.play_arrow_rounded,
                                        size: 15,
                                        color: Color(0xFF1F4FD0),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.play_circle_fill_rounded,
                        color: Colors.white,
                        size: 78,
                      ),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 12),
                ],
                Column(
                  children: IntroReveal.stagger(2, [
                    _SectionCard(
                      icon: Icons.description_rounded,
                      iconColor: const Color(0xFF1D4ED8),
                      title: strings.t('topics'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TopicsPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SectionCard(
                      icon: Icons.receipt_long_rounded,
                      iconColor: const Color(0xFF16A34A),
                      title: strings.t('tickets'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TicketsPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SectionCard(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: const Color(0xFFEA580C),
                      title: strings.t('marathon'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MarathonPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SectionCard(
                      icon: Icons.tune_rounded,
                      iconColor: const Color(0xFF7C3AED),
                      title: strings.t('custom_tests'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CustomTestsPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SectionCard(
                      icon: Icons.close_rounded,
                      iconColor: const Color(0xFFDC2626),
                      title: strings.t('mistakes'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MistakesPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SectionCard(
                      icon: Icons.menu_book_rounded,
                      iconColor: const Color(0xFFD97706),
                      title: strings.t('answers'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AnswersPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SectionCard(
                      icon: Icons.check_circle_rounded,
                      iconColor: const Color(0xFF059669),
                      title: strings.t('exam'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ExamPage(
                            session: session,
                            onSessionUpdated: onSessionUpdated,
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                IntroReveal(
                  order: 9,
                  child: _TheorySection(session: session, onSessionUpdated: onSessionUpdated),
                ),
                const SizedBox(height: 16),
                IntroReveal(order: 10, child: SocialLinksRow(links: socialLinks)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openProfileSheet(BuildContext context) {
    final strings = AppStrings.of(context);
    final phoneCandidates = <String?>[
      session.user['phone']?.toString(),
      session.user['phoneNumber']?.toString(),
      session.user['mobile']?.toString(),
      session.user['tel']?.toString(),
    ];
    String phone = '';
    for (final candidate in phoneCandidates) {
      final value = candidate?.trim();
      if (value != null && value.isNotEmpty) {
        phone = value;
        break;
      }
    }

    final nameController = TextEditingController(
      text: (session.user['full_name'] ?? '').toString().trim(),
    );

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        bool actionLoading = false;
        bool nameSaving = false;
        String savedName = nameController.text;

        Future<bool> confirmDeleteAccount() async {
          final result = await showDialog<bool>(
            context: sheetContext,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                title: Text(strings.t('delete_account_title')),
                content: Text(
                  strings.t('delete_account_message'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text(strings.t('cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(strings.t('confirm')),
                  ),
                ],
              );
            },
          );
          return result ?? false;
        }

        final bottomInset = sheetBottomInset(sheetContext);
        return MediaQuery.removePadding(
          context: sheetContext,
          removeBottom: true,
          child: StatefulBuilder(
            builder: (sheetContext, setSheetState) {
              Future<void> deleteAccount() async {
                if (actionLoading) return;
                final accepted = await confirmDeleteAccount();
                if (!accepted) return;
                setSheetState(() => actionLoading = true);
                try {
                  await ApiClient.deleteAccount(session.accessToken);
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop();
                    onLogout();
                  }
                } catch (e) {
                  if (sheetContext.mounted) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceFirst('Exception: ', ''),
                        ),
                      ),
                    );
                  }
                } finally {
                  if (sheetContext.mounted) {
                    setSheetState(() => actionLoading = false);
                  }
                }
              }

              Future<void> saveName() async {
                if (nameSaving) return;
                FocusScope.of(sheetContext).unfocus();
                setSheetState(() => nameSaving = true);
                try {
                  final user = await ApiClient.updateProfileName(
                    accessToken: session.accessToken,
                    fullName: nameController.text.trim(),
                  );
                  onSessionUpdated(
                    session.copyWith(user: {...session.user, ...user}),
                  );
                  savedName = (user['full_name'] ?? '').toString().trim();
                  nameController.text = savedName;
                  if (sheetContext.mounted) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      SnackBar(content: Text(strings.t('profile_name_saved'))),
                    );
                  }
                } catch (e) {
                  if (sheetContext.mounted) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceFirst('Exception: ', ''),
                        ),
                      ),
                    );
                  }
                } finally {
                  if (sheetContext.mounted) {
                    setSheetState(() => nameSaving = false);
                  }
                }
              }

              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
                ),
                child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(18, 14, 18, bottomInset),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceTint,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            color: AppColors.primary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                savedName.isNotEmpty
                                    ? savedName
                                    : strings.t('default_user_name'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                phone.isNotEmpty ? phone : strings.t('profile'),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nameController,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => saveName(),
                            style: TextStyle(color: AppColors.text),
                            decoration: InputDecoration(
                              labelText: strings.t('profile_name_label'),
                              hintText: strings.t('default_user_name'),
                              counterText: '',
                              filled: true,
                              fillColor: AppColors.surfaceTint,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: nameSaving ? null : saveName,
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: nameSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(strings.t('save')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Parolsiz (Telegram orqali kirgan) foydalanuvchilarda parolni almashtirish yo'q.
                    if (session.user['has_password'] != false) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: onChangePassword,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: Icon(Icons.lock_reset_rounded),
                        label: Text(strings.t('change_password')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (Platform.isMacOS) {
                            launchUrl(
                              Uri.parse('https://topshirdi.uz/privacy'),
                              mode: LaunchMode.externalApplication,
                            );
                            return;
                          }
                          Navigator.of(sheetContext).push(
                            MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyPage(),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text,
                          side: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.9),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: Icon(Icons.policy_outlined, size: 18),
                        label: Text(
                          strings.t('privacy_policy'),
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const UiScalePicker(),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onLogout();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Text(strings.t('logout')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: actionLoading ? null : deleteAccount,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Text(strings.t('delete_account')),
                      ),
                    ),
                  ],
                ),
                ),
                ),
              );
            },
          ),
        );
      },
    ).whenComplete(nameController.dispose);
  }

  void _openSettingsSheet(BuildContext context) {
    showAppSheet<void>(
      context: context,
      builder: (_) => _SettingsSheet(onThemeModeChanged: onThemeModeChanged),
    );
  }

  void _openLanguageSheet(BuildContext context) {
    final strings = AppStrings.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(18, 14, 18, sheetBottomInset(sheetContext)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                strings.t('choose_language'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                strings.t('choose_language_desc'),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              _LanguageOption(
                code: AppLanguageStore.uzLatn,
                label: strings.t('uz_latn'),
                selected: AppLanguageScope.of(context).languageCode ==
                    AppLanguageStore.uzLatn,
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  onLanguageChanged(AppLanguageStore.uzLatn);
                },
              ),
              const SizedBox(height: 10),
              _LanguageOption(
                code: AppLanguageStore.uzCyrl,
                label: strings.t('uz_cyrl'),
                selected: AppLanguageScope.of(context).languageCode ==
                    AppLanguageStore.uzCyrl,
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  onLanguageChanged(AppLanguageStore.uzCyrl);
                },
              ),
              const SizedBox(height: 10),
              _LanguageOption(
                code: AppLanguageStore.ru,
                label: strings.t('ru'),
                selected:
                    AppLanguageScope.of(context).languageCode == AppLanguageStore.ru,
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  onLanguageChanged(AppLanguageStore.ru);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// ignore: unused_element
class _OfflineStatusBanner extends StatelessWidget {
  const _OfflineStatusBanner({
    required this.ready,
    required this.title,
    required this.subtitle,
    required this.manifest,
  });

  final bool ready;
  final String title;
  final String subtitle;
  final OfflineManifest? manifest;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode;
    final borderColor = ready
        ? const Color(0xFF16A34A).withValues(alpha: isDark ? 0.35 : 0.25)
        : const Color(0xFF1D4ED8).withValues(alpha: isDark ? 0.35 : 0.25);
    final background = ready
        ? const LinearGradient(
            colors: [Color(0xFF0F2A22), Color(0xFF102C1E)],
          )
        : const LinearGradient(
            colors: [Color(0xFF132238), Color(0xFF172B46)],
          );

    final topics = manifest?.topics.count ?? 0;
    final tickets = manifest?.tickets.count ?? 0;
    final customTests = manifest?.customTests.count ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: ready
                  ? const Color(0xFF16A34A).withValues(alpha: 0.16)
                  : const Color(0xFF1D4ED8).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              ready ? Icons.cloud_done_rounded : Icons.sync_rounded,
              color: ready ? const Color(0xFF4ADE80) : const Color(0xFF5BA8FF),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniCountChip(label: 'Mavzular', value: topics),
                    _MiniCountChip(label: 'Biletlar', value: tickets),
                    _MiniCountChip(label: 'Testlar', value: customTests),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCountChip extends StatelessWidget {
  const _MiniCountChip({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Saytdagi "Nazariya" bo'limlari va imtihon markazlari.
/// Ikki ustunli tugma nomi: eng uzun so'z sig'masa shrift kichrayadi (so'z o'rtasidan bo'linmaydi).
class _TileTitle extends StatelessWidget {
  const _TileTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(
      TextStyle(fontSize: 13, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.text),
    );
    return LayoutBuilder(
      builder: (context, box) {
        var widest = 0.0;
        for (final word in text.split(' ')) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          if (painter.width > widest) widest = painter.width;
          painter.dispose();
        }
        final fit = widest > box.maxWidth ? box.maxWidth / widest * 0.97 : 1.0;
        return Text(text, maxLines: 2, style: style.copyWith(fontSize: 13 * fit));
      },
    );
  }
}

class _TheorySection extends StatelessWidget {
  const _TheorySection({required this.session, required this.onSessionUpdated});

  final AuthSession session;
  final ValueChanged<AuthSession>? onSessionUpdated;

  @override
  Widget build(BuildContext context) {
    AppStrings.of(context); // til o'zgarsa qayta chizilsin
    void open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

    Widget tile(IconData icon, Color color, String key, Widget page) => Expanded(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => open(page),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: Colors.white, size: 21),
                ),
                const SizedBox(width: 8),
                Expanded(child: _TileTitle(tr(key))),
              ],
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('home.theoryTitle'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
        const SizedBox(height: 8),
        Row(
          children: [
            tile(Icons.menu_book_rounded, const Color(0xFF059669), 'home.rulesTitle', const RulesPage()),
            const SizedBox(width: 8),
            tile(
              Icons.signpost_rounded,
              const Color(0xFFE11D48),
              'home.roadSignsTitle',
              RoadSignsPage(session: session, onSessionUpdated: onSessionUpdated),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            tile(Icons.balance_rounded, const Color(0xFF7C3AED), 'home.finesTitle', const FinesPage()),
            const SizedBox(width: 8),
            tile(Icons.bolt_rounded, const Color(0xFFD97706), 'home.cheatsTitle', const CheatsheetsPage()),
          ],
        ),
        const SizedBox(height: 8),
        _SectionCard(
          icon: Icons.location_on_rounded,
          iconColor: const Color(0xFF0284C7),
          title: tr('home.centersTitle'),
          onTap: () => open(const CentersPage()),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 10,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFB5B8C0),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sozlamalar: yorug‘/tungi rejim va interfeys o‘lchami.
class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.onThemeModeChanged});

  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    Theme.of(context); // Mavzu almashganda oyna ranglari ham yangilansin.
    final dark = AppColors.isDarkMode;
    final heading = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.text,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.t('settings'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 16),
        Text(strings.t('appearance'), style: heading),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ThemeOption(
                icon: Icons.light_mode_rounded,
                iconColor: const Color(0xFFF59E0B),
                label: strings.t('theme_light'),
                selected: !dark,
                onTap: () => onThemeModeChanged(ThemeMode.light),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ThemeOption(
                icon: Icons.dark_mode_rounded,
                iconColor: const Color(0xFF0EA5E9),
                label: strings.t('theme_dark'),
                selected: dark,
                onTap: () => onThemeModeChanged(ThemeMode.dark),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const UiScalePicker(),
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? AppColors.surfaceTint : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 92,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 34, color: iconColor),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String code;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surfaceTint : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.38)
                  : AppColors.border.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            children: [
              LanguageFlag(code),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionPage extends StatelessWidget {
  const SectionPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(onBack: () => Navigator.of(context).pop()),
              const SizedBox(height: 18),
              Expanded(
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
              color: AppColors.surface,
              shape: const CircleBorder(),
          child: InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 46,
              height: 46,
              child: Icon(Icons.arrow_back_rounded),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Text(
          AppStrings.of(context).t('section_title'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}
