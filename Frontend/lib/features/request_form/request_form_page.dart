import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/info_banner.dart';
import '../../models/project_location.dart';
import '../../models/media_attachment.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../services/requests_api.dart';
import 'guest_request_session.dart';
import 'media/media_section.dart' show MediaThumbnail;
import 'pending_request.dart';
import 'request_form_controller.dart';
import 'steps/details_step.dart';
import 'steps/questions_step.dart';
import 'steps/services_step.dart';

/// Dynamic request form: 1. choose services, 2. answer each service's
/// questions, 3. address / date / description / media, then POST /requests.
/// Visitors who are not logged in add their contact details on step 3 and
/// send without an account (POST /requests/guest).
class RequestFormPage extends StatefulWidget {
  const RequestFormPage({super.key, this.preselectedServiceId, this.sendPending = false});

  /// From `/anfrage?leistung=ID` (a service card): that trade is chosen and
  /// the form starts with its questions.
  final int? preselectedServiceId;

  /// `/anfrage?senden=1`: back from login; a kept form is sent right away.
  final bool sendPending;

  @override
  State<RequestFormPage> createState() => _RequestFormPageState();
}

class _RequestFormPageState extends State<RequestFormPage> {
  late final RequestFormController _form;

  /// Handed to [PendingRequestStore] for the login: not disposed here.
  bool _parked = false;
  final _scroll = ScrollController();
  final Map<String, GlobalKey> _keys = {};

  GlobalKey _keyFor(String errorKey) => _keys.putIfAbsent(errorKey, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    final kept = context.read<PendingRequestStore>().take();
    _form =
        kept ??
        RequestFormController(
          catalog: context.read<CatalogProvider>(),
          api: context.read<RequestsApi>(),
          user: context.read<AuthProvider>().user,
          preselectedServiceId: widget.preselectedServiceId,
          guestContact: context.read<GuestRequestSession>().contact,
          location: context.read<ProjectLocation>().value,
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CatalogProvider>().load();
      if (kept != null && widget.sendPending && context.read<AuthProvider>().isAuthenticated) {
        _primaryAction();
      }
    });
  }

  @override
  void dispose() {
    if (!_parked) _form.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _primaryAction() async {
    final l10n = context.l10n;
    FocusScope.of(context).unfocus();
    if (_form.step == RequestFormStep.details) {
      _form.guest = !context.read<AuthProvider>().isAuthenticated;
      final ok = await _form.submit(l10n);
      if (!mounted) return;
      if (ok) {
        final sent = _form.guestResult;
        if (sent != null) {
          // Lets the registration (optional) take this request over.
          context.read<GuestRequestSession>().remember(
                contact: _form.guestContact,
                claimToken: sent.claimToken,
                street: _form.street,
                zip: _form.zip,
                city: _form.city,
              );
        }
        _scrollToTop();
        // The request exists now; upload the picked files to it.
        unawaited(_form.uploadAll(l10n));
      } else {
        _scrollToFirstError();
      }
    } else {
      _form.next(l10n) ? _scrollToTop() : _scrollToFirstError();
    }
  }

  /// Guests who already have an account: log in; the entries are kept and
  /// the request is sent from the account right after the login.
  void _logInInstead() {
    _parked = true;
    context.read<PendingRequestStore>().park(_form);
    context.go(AppRoutes.loginWithReturn(pendingRequestReturnPath));
  }

  void _back() {
    _form.back();
    _scrollToTop();
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  /// Brings the first invalid field into view (after the step is rebuilt).
  void _scrollToFirstError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final key in _form.orderedErrorKeys) {
        final fieldContext = _keys[key]?.currentContext;
        if (fieldContext != null && fieldContext.mounted) {
          Scrollable.ensureVisible(fieldContext, alignment: 0.1, duration: const Duration(milliseconds: 300));
          return;
        }
      }
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) {
        final result = _form.result;
        if (result != null) {
          return _SuccessView(number: result.number, form: _form, guest: _form.guestResult != null);
        }
        final guest = !context.watch<AuthProvider>().isAuthenticated;
        _form.guest = guest;
        // A service link for a trade that does not exist (any more): choose one.
        if (_form.step == RequestFormStep.questions &&
            _form.selectedServices.isEmpty &&
            context.watch<CatalogProvider>().services.isNotEmpty) {
          _form.step = RequestFormStep.services;
        }

        final step = switch (_form.step) {
          RequestFormStep.services => ServicesStep(controller: _form, keyFor: _keyFor),
          RequestFormStep.questions => QuestionsStep(controller: _form, keyFor: _keyFor),
          RequestFormStep.details => DetailsStep(controller: _form, keyFor: _keyFor),
        };

        return Column(
          children: [
            _FormHeader(step: _form.step),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                child: ContentWidth(
                  verticalPadding: 28,
                  maxWidth: 960,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_form.bannerError != null) ...[
                        InfoBanner(key: const ValueKey('form-banner'), message: _form.bannerError!, icon: Icons.error_outline, isError: true),
                        const SizedBox(height: 20),
                      ],
                      if (guest && _form.step == RequestFormStep.details) ...[
                        _GuestNote(onLogIn: _logInInstead),
                        const SizedBox(height: 20),
                      ],
                      step,
                    ],
                  ),
                ),
              ),
            ),
            _BottomBar(
              step: _form.step,
              selectedCount: _form.selectedServices.length,
              submitting: _form.submitting,
              onBack: _back,
              onPrimary: _primaryAction,
            ),
          ],
        );
      },
    );
  }
}

class _FormHeader extends StatelessWidget {
  const _FormHeader({required this.step});

  final RequestFormStep step;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final labels = [l10n.formStepServices, l10n.formStepQuestions, l10n.formStepDetails];
    final compact = Breakpoints.isCompact(context);

    return DecoratedBox(
      key: const ValueKey('request-form-header'),
      decoration: BoxDecoration(
        color: palette.ink,
        borderRadius: compact ? null : AppRadius.xlAll,
      ),
      child: ContentWidth(
        maxWidth: 960,
        verticalPadding: compact ? 16 : 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.requestFormTitle, style: (compact ? text.titleLarge : text.headlineSmall)?.copyWith(color: palette.onInk)),
            const SizedBox(height: 12),
            if (compact)
              Text('${l10n.formStepOf(step.index + 1, labels.length)} · ${labels[step.index]}', style: text.bodyMedium?.copyWith(color: palette.onInkMuted))
            else
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++) ...[
                    if (i > 0)
                      Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: i <= step.index ? palette.accent : palette.onInkMuted.withValues(alpha: 0.3),
                        ),
                      ),
                    _StepDot(index: i, current: step.index, label: labels[i]),
                  ],
                ],
              ),
            if (compact) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (step.index + 1) / labels.length,
                color: palette.accent,
                backgroundColor: palette.onInkMuted.withValues(alpha: 0.3),
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.index, required this.current, required this.label});

  final int index;
  final int current;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final done = index < current;
    final active = index == current;
    return Semantics(
      selected: active,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: done || active ? palette.accent : palette.inkRaised,
            foregroundColor: done || active ? palette.onAccent : palette.onInk,
            child: done ? const Icon(Icons.check_rounded, size: 16) : Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: active ? palette.onInk : palette.onInkMuted, fontWeight: active ? FontWeight.w700 : FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.step,
    required this.selectedCount,
    required this.submitting,
    required this.onBack,
    required this.onPrimary,
  });

  final RequestFormStep step;
  final int selectedCount;
  final bool submitting;
  final VoidCallback onBack;
  final VoidCallback onPrimary;

  Widget _backButton(AppLocalizations l10n, {EdgeInsets? padding}) => OutlinedButton(
    onPressed: submitting ? null : onBack,
    style: padding == null ? null : OutlinedButton.styleFrom(padding: padding),
    child: Text(l10n.formBack, textAlign: TextAlign.center),
  );

  Widget _primaryButton(AppLocalizations l10n, bool last, {EdgeInsets? padding}) => FilledButton(
    key: const ValueKey('form-primary'),
    onPressed: submitting ? null : onPrimary,
    style: padding == null ? null : FilledButton.styleFrom(padding: padding),
    child: submitting
        ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Text(last ? l10n.formSubmit : l10n.formNext, textAlign: TextAlign.center),
  );

  /// Phones: buttons share the width; labels may wrap instead of overflowing.
  Widget _compactRow(AppLocalizations l10n, bool last) {
    const padding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);
    return Row(
      children: [
        if (step != RequestFormStep.services) ...[Expanded(flex: 2, child: _backButton(l10n, padding: padding)), const SizedBox(width: 12)],
        Expanded(flex: 3, child: _primaryButton(l10n, last, padding: padding)),
      ],
    );
  }

  Widget _wideRow(BuildContext context, AppLocalizations l10n, bool last) => Row(
    children: [
      if (step != RequestFormStep.services) _backButton(l10n),
      const Spacer(),
      Text(l10n.formServicesSelected(selectedCount), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.palette.textMuted)),
      const SizedBox(width: 16),
      _primaryButton(l10n, last),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = step == RequestFormStep.details;
    final compact = Breakpoints.isCompact(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surfaceRaised,
        border: Border(top: BorderSide(color: context.palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: ContentWidth(maxWidth: 960, verticalPadding: 12, child: compact ? _compactRow(l10n, last) : _wideRow(context, l10n, last)),
      ),
    );
  }
}

/// Last step, not logged in: sending works without an account; existing
/// customers can log in instead.
class _GuestNote extends StatelessWidget {
  const _GuestNote({required this.onLogIn});

  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey('form-guest-info'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(message: l10n.formGuestInfo, icon: Icons.lock_open_rounded),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const ValueKey('form-guest-login'),
            onPressed: onLogIn,
            icon: const Icon(Icons.login_rounded),
            label: Text(l10n.formGuestLogin),
          ),
        ),
      ],
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.number, required this.form, required this.guest});

  final String number;
  final RequestFormController form;

  /// Sent without an account: no "my requests"; registration is offered.
  final bool guest;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final media = form.media;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            semanticContainer: false,
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: context.palette.accentSoft,
                    foregroundColor: context.palette.onAccentSoft,
                    child: const Icon(Icons.check_rounded, size: 36),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.formSuccessTitle, style: text.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Text(
                    guest ? l10n.formGuestSuccessText : l10n.formSuccessText,
                    style: text.bodyLarge?.copyWith(color: context.palette.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  SelectableText(number, style: text.headlineMedium?.copyWith(letterSpacing: 1)),
                  if (media.isNotEmpty) ...[const SizedBox(height: 24), _UploadList(form: form)],
                  if (guest) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    Text(l10n.formGuestAccountTitle, style: text.titleMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(l10n.formGuestAccountText, style: text.bodyMedium?.copyWith(color: context.palette.textMuted), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (guest)
                        FilledButton(
                          key: const ValueKey('guest-create-account'),
                          // After signing up the customer sees the request in "Meine Anfragen".
                          onPressed: () => context.go(Uri(path: AppRoutes.register, queryParameters: {'from': AppRoutes.requests}).toString()),
                          child: Text(l10n.formGuestCreateAccount),
                        )
                      else
                        FilledButton(onPressed: () => context.go(AppRoutes.requests), child: Text(l10n.formToMyRequests)),
                      if (!guest && form.result != null)
                        OutlinedButton.icon(
                          onPressed: () => context.go(AppRoutes.bookAppointment(form.result!.id, inspection: true)),
                          icon: const Icon(Icons.home_work_outlined),
                          label: Text(Localizations.localeOf(context).languageCode == 'de'
                              ? 'Kostenlose Besichtigung vor Ort anfragen'
                              : 'Request a free on-site inspection'),
                        ),
                      OutlinedButton(onPressed: () => context.go(AppRoutes.home), child: Text(l10n.backToHome)),
                    ],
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

/// Upload progress of every picked file, with retry for failed ones.
class _UploadList extends StatelessWidget {
  const _UploadList({required this.form});

  final RequestFormController form;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final media = form.media;
    final running = form.uploadsRunning;
    final failed = form.uploadsFailed;

    final String summary;
    if (running) {
      summary = l10n.uploadInProgress(form.uploadsDone, media.length);
    } else if (failed > 0) {
      summary = l10n.uploadSomeFailed(failed);
    } else {
      summary = l10n.uploadAllDone;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.uploadTitle, style: text.titleMedium),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            summary,
            key: const ValueKey('upload-summary'),
            style: text.bodyMedium?.copyWith(color: failed > 0 && !running ? context.palette.error : context.palette.textMuted),
          ),
        ),
        if (running) ...[const SizedBox(height: 4), Text(l10n.uploadKeepOpen, style: text.bodySmall?.copyWith(color: context.palette.textMuted))],
        const SizedBox(height: 8),
        for (final m in media) _UploadRow(key: ValueKey('upload-${m.name}'), attachment: m, upload: form.uploadOf(m), onRetry: () => form.retryUpload(m, l10n)),
      ],
    );
  }
}

class _UploadRow extends StatelessWidget {
  const _UploadRow({super.key, required this.attachment, required this.upload, required this.onRetry});

  final MediaAttachment attachment;
  final MediaUpload? upload;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final status = upload?.status ?? UploadStatus.waiting;

    final Widget trailing = switch (status) {
      UploadStatus.done => Tooltip(
        message: l10n.uploadDone,
        child: Icon(Icons.check_circle_rounded, color: context.palette.success),
      ),
      UploadStatus.failed => TextButton(onPressed: onRetry, child: Text(l10n.retry)),
      _ => const SizedBox.shrink(),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          MediaThumbnail(attachment: attachment, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(attachment.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                switch (status) {
                  UploadStatus.waiting => Text(l10n.uploadWaiting, style: text.bodySmall),
                  UploadStatus.uploading => LinearProgressIndicator(
                    value: upload?.progress,
                    color: context.palette.text,
                    backgroundColor: context.palette.border,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  UploadStatus.done => Text(l10n.uploadDone, style: text.bodySmall),
                  UploadStatus.failed => Text(upload?.error ?? l10n.errorUnknown, style: text.bodySmall?.copyWith(color: context.palette.error)),
                },
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
