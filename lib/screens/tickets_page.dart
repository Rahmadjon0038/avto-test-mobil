import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../models/auth_session.dart';
import '../models/ticket_summary.dart';
import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/ticket_test_progress_store.dart';
import '../utils/friendly_error_message.dart';
import 'ticket_test_page.dart';

class TicketsPage extends StatefulWidget {
  const TicketsPage({super.key, required this.session, this.onSessionUpdated});

  final AuthSession session;
  final ValueChanged<AuthSession>? onSessionUpdated;

  @override
  State<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends State<TicketsPage> {
  late Future<_TicketsLoadResult> _ticketsFuture;
  late String _accessToken;
  String? _languageCode;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _accessToken = widget.session.accessToken;
    _languageCode = AppLanguageStore.currentCode;
    _ticketsFuture = _loadTickets();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentLanguage = AppLanguageScope.of(context).languageCode;
    if (_languageCode == currentLanguage) return;
    _languageCode = currentLanguage;
    setState(() {
      _ticketsFuture = _loadTickets();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<_TicketsLoadResult> _loadTickets() async {
    try {
      return await _fetch(_accessToken);
    } on ApiException catch (error) {
      if (error.statusCode != 401 ||
          widget.session.refreshToken == null ||
          widget.session.refreshToken!.isEmpty) {
        rethrow;
      }

      final refreshed = await ApiClient.refresh(widget.session.refreshToken!);
      if (!mounted) {
        return const _TicketsLoadResult(
          tickets: <TicketSummary>[],
          progressByTicketId: <String, TicketTestResult>{},
        );
      }
      final active = refreshed.copyWith(user: widget.session.user);

      setState(() {
        _accessToken = active.accessToken;
      });
      widget.onSessionUpdated?.call(active);

      return _fetch(active.accessToken);
    }
  }

  // Server natijasi (sayt bilan umumiy) ustun; yuborilmay qolgan lokal natija ham ko'rsatiladi.
  Future<_TicketsLoadResult> _fetch(String accessToken) async {
    final serverFuture = ApiClient.ticketResults(accessToken);
    final tickets = await ApiClient.tickets(accessToken);
    final server = await serverFuture;
    final local = await TicketTestProgressStore.loadAll();

    final results = <String, TicketTestResult>{};
    for (final entry in local.entries) {
      final result = entry.value.result;
      if (result == null) continue;
      // Sinxronlangan natija serverda yo'q bo'lsa — boshqa joyda tozalangan.
      if (server != null && result.synced && !server.containsKey(entry.key)) {
        await TicketTestProgressStore.clear(entry.key);
        continue;
      }
      results[entry.key] = result;
    }
    server?.forEach((ticketId, row) {
      results[ticketId] = TicketTestResult(
        correct: row.correct,
        wrong: row.wrong,
        total: row.total,
        unanswered: (row.total - row.correct - row.wrong).clamp(0, row.total),
        percent: row.total == 0 ? 0 : (row.correct * 100 / row.total).round(),
        updatedAt: DateTime.now(),
        synced: true,
      );
    });
    return _TicketsLoadResult(tickets: tickets, progressByTicketId: results);
  }

  Future<void> _clearResults({String? ticketId}) async {
    final strings = AppStrings.of(context);
    if (ticketId == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.t('clear_all_title')),
          content: Text(strings.t('clear_all_confirm')),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(strings.t('close'))),
            FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(strings.t('clear'))),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      await ApiClient.clearTicketResults(accessToken: _accessToken, ticketId: ticketId);
      if (ticketId == null) {
        await TicketTestProgressStore.clearAll();
      } else {
        await TicketTestProgressStore.clear(ticketId);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(context, error))));
      return;
    }
    if (!mounted) return;
    setState(() {
      _ticketsFuture = _loadTickets();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FutureBuilder<_TicketsLoadResult>(
                future: _ticketsFuture,
                builder: (context, snapshot) => _TicketsHeader(
                  onBack: () => Navigator.of(context).pop(),
                  onClearAll: (snapshot.data?.progressByTicketId.isNotEmpty ?? false) ? () => _clearResults() : null,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: FutureBuilder<_TicketsLoadResult>(
                  future: _ticketsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const _TicketsLoader();
                    }

                    if (snapshot.hasError) {
                      return _TicketsError(
                        message: friendlyErrorMessage(context, snapshot.error),
                        onRetry: () {
                          setState(() {
                            _ticketsFuture = _loadTickets();
                          });
                        },
                      );
                    }

                    final data =
                        snapshot.data ??
                        const _TicketsLoadResult(
                          tickets: <TicketSummary>[],
                          progressByTicketId: <String, TicketTestResult>{},
                        );
                    final tickets = data.tickets;
                    if (tickets.isEmpty) {
                      return const _TicketsEmpty();
                    }

                    return ListView.separated(
                      key: const PageStorageKey<String>('tickets-list'),
                      controller: _scrollController,
                      itemCount: tickets.length,
                      physics: const BouncingScrollPhysics(),
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final ticket = tickets[index];
                        return _TicketCard(
                          ticket: ticket,
                          progress: data.progressByTicketId[ticket.id],
                          onClear: () => _clearResults(ticketId: ticket.id),
                          onTap: ticket.locked
                              ? null
                              : () async {
                                  final shouldRefresh =
                                      await Navigator.of(context).push<bool>(
                                        MaterialPageRoute(
                                          builder: (_) => TicketTestPage(
                                            session: widget.session,
                                            onSessionUpdated:
                                                widget.onSessionUpdated,
                                            ticket: ticket,
                                          ),
                                        ),
                                      );
                                  if (shouldRefresh != false && mounted) {
                                    setState(() {
                                      _ticketsFuture = _loadTickets();
                                    });
                                  }
                                },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketsHeader extends StatelessWidget {
  const _TicketsHeader({required this.onBack, this.onClearAll});

  final VoidCallback onBack;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Row(
      children: [
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.arrow_back_rounded),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Sarlavha bir qatorda qoladi: joy yetmasa biroz kichrayadi.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              strings.t('tickets'),
              maxLines: 1,
              style: TextStyle(fontSize: 16, height: 1.2, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
          ),
        ),
        if (onClearAll != null)
          TextButton.icon(
            onPressed: onClearAll,
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: Text(strings.t('clear'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.danger,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              visualDensity: VisualDensity.compact,
            ),
          ),
      ],
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onTap, required this.onClear, this.progress});

  final VoidCallback onClear;

  final TicketSummary ticket;
  final VoidCallback? onTap;
  final TicketTestResult? progress;

  @override
  Widget build(BuildContext context) {
    final locked = ticket.locked;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: locked ? AppColors.surfaceSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: locked
                  ? AppColors.border.withValues(alpha: 0.55)
                  : AppColors.border.withValues(alpha: 0.75),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: locked ? AppColors.surfaceTint : AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  locked ? Icons.lock_rounded : Icons.receipt_long_rounded,
                  color: locked ? AppColors.textSoft : Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 6),
                      _TicketProgressPreview(progress: progress!, onClear: onClear),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                locked
                    ? Icons.lock_outline_rounded
                    : Icons.chevron_right_rounded,
                color: AppColors.textSoft,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketsLoader extends StatelessWidget {
  const _TicketsLoader();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _TicketsLoadResult {
  const _TicketsLoadResult({
    required this.tickets,
    required this.progressByTicketId,
  });

  final List<TicketSummary> tickets;
  final Map<String, TicketTestResult> progressByTicketId;
}

class _TicketProgressPreview extends StatelessWidget {
  const _TicketProgressPreview({required this.progress, required this.onClear});

  final TicketTestResult progress;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final percent = progress.total <= 0 ? 0 : progress.percent.clamp(0, 100);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings
                    .t('last_result')
                    .replaceFirst('{correct}', '${progress.correct}')
                    .replaceFirst('{wrong}', '${progress.wrong}'),
                style: TextStyle(fontSize: 11.5, height: 1.25, fontWeight: FontWeight.w600, color: AppColors.textMuted),
              ),
            ),
            InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  strings.t('clear'),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.danger),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 5,
            value: percent / 100,
            backgroundColor: AppColors.surfaceSoft,
            valueColor: AlwaysStoppedAnimation<Color>(
              percent >= 70
                  ? const Color(0xFF21A65B)
                  : percent >= 40
                  ? const Color(0xFFF0A23A)
                  : const Color(0xFFD64545),
            ),
          ),
        ),
      ],
    );
  }
}

class _TicketsEmpty extends StatelessWidget {
  const _TicketsEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        AppStrings.of(context).t('no_content'),
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _TicketsError extends StatelessWidget {
  const _TicketsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: Text(AppStrings.of(context).t('retry_load')),
            ),
          ],
        ),
      ),
    );
  }
}
