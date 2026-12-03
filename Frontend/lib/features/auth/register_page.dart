import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/l10n/l10n.dart';
import '../../core/router/app_routes.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../request_form/guest_request_session.dart';
import '../request_form/pending_request.dart';
import 'auth_form_layout.dart';
import 'validators.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, this.from});

  final String? from;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _c = {
    for (final f in const ['first_name', 'last_name', 'email', 'password', 'phone']) f: TextEditingController(),
  };
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    // After a request sent without an account: same name, email and phone.
    final sent = context.read<GuestRequestSession>().contact;
    if (sent != null) {
      _c['first_name']!.text = sent.firstName.trim();
      _c['last_name']!.text = sent.lastName.trim();
      _c['email']!.text = sent.email.trim();
      _c['phone']!.text = sent.phone.trim();
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final guestSession = context.read<GuestRequestSession>();

    setState(() => _busy = true);
    try {
      final user = await auth.register(
        RegistrationData(
          firstName: _c['first_name']!.text,
          lastName: _c['last_name']!.text,
          email: _c['email']!.text,
          password: _c['password']!.text,
          phone: _c['phone']!.text,
          // Takes over the request sent from this device without an account.
          street: guestSession.claimFor(_c['email']!.text) == null ? null : guestSession.street,
          zip: guestSession.claimFor(_c['email']!.text) == null ? null : guestSession.zip,
          city: guestSession.claimFor(_c['email']!.text) == null ? null : guestSession.city,
          guestClaimToken: guestSession.claimFor(_c['email']!.text),
        ),
      );
      guestSession.clear();
      messenger.showSnackBar(SnackBar(content: Text(l10n.welcomeUser(user.firstName))));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = describeError(l10n, e);
        _fieldErrors = e.fieldErrors;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final v = AuthValidators(l10n);

    Widget field(
      String key,
      String label, {
      FormFieldValidator<String>? validator,
      TextInputType? keyboard,
      Iterable<String>? autofill,
      TextCapitalization caps = TextCapitalization.none,
    }) {
      return TextFormField(
        controller: _c[key],
        validator: validator,
        forceErrorText: _fieldErrors[key],
        keyboardType: keyboard,
        autofillHints: autofill,
        textCapitalization: caps,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label),
      );
    }

    /// Two fields side by side when there is room, stacked otherwise.
    Widget pair(Widget a, Widget b, {int flexA = 1, int flexB = 1}) => LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 420
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: flexA, child: a),
                const SizedBox(width: 12),
                Expanded(flex: flexB, child: b),
              ],
            )
          : Column(children: [a, const SizedBox(height: 16), b]),
    );

    const gap = SizedBox(height: 16);

    final requestWaiting = widget.from == pendingRequestReturnPath && context.read<PendingRequestStore>().hasPending;
    return AuthFormLayout(
      title: l10n.registerTitle,
      subtitle: l10n.registerSubtitle,
      notice: requestWaiting ? l10n.authPendingRequest : null,
      maxWidth: 560,
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[InfoBanner(message: _error!, icon: Icons.error_outline, isError: true), gap],
              pair(
                field('first_name', l10n.fieldFirstName, validator: v.required, autofill: const [AutofillHints.givenName], caps: TextCapitalization.words),
                field('last_name', l10n.fieldLastName, validator: v.required, autofill: const [AutofillHints.familyName], caps: TextCapitalization.words),
              ),
              gap,
              field('email', l10n.fieldEmail, validator: v.email, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
              gap,
              PasswordField(
                controller: _c['password']!,
                label: l10n.fieldPassword,
                showLabel: l10n.showPassword,
                hideLabel: l10n.hidePassword,
                helperText: l10n.passwordHint,
                validator: v.newPassword,
                errorText: _fieldErrors['password'],
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
              ),
              gap,
              // Address and company are asked where they are needed (request
              // form, profile), not at sign-up.
              field('phone', l10n.fieldPhone, keyboard: TextInputType.phone, autofill: const [AutofillHints.telephoneNumber]),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : Text(l10n.registerButton),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.registerHasAccount),
                  TextButton(
                    onPressed: () => context.go(widget.from == null ? AppRoutes.login : AppRoutes.loginWithReturn(widget.from!)),
                    child: Text(l10n.registerLoginLink),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
