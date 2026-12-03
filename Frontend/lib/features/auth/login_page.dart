import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/l10n/l10n.dart';
import '../../core/router/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../request_form/pending_request.dart';
import 'auth_form_layout.dart';
import 'validators.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.from});

  /// Page to return to after login (set by the router redirect).
  final String? from;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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

    setState(() => _busy = true);
    try {
      final user = await auth.login(email: _email.text, password: _password.text);
      // The router redirect (refreshListenable) now leaves this page.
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
    final validators = AuthValidators(l10n);
    final cameFromProtectedPage = safeReturnPath(widget.from) != null;
    final requestWaiting = widget.from == pendingRequestReturnPath && context.read<PendingRequestStore>().hasPending;

    return AuthFormLayout(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      notice: requestWaiting
          ? l10n.authPendingRequest
          : cameFromProtectedPage
          ? l10n.loginRequiredInfo
          : null,
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[InfoBanner(message: _error!, icon: Icons.error_outline, isError: true), const SizedBox(height: 16)],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                autocorrect: false,
                validator: validators.email,
                forceErrorText: _fieldErrors['email'],
                decoration: InputDecoration(labelText: l10n.fieldEmail),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: l10n.fieldPassword,
                showLabel: l10n.showPassword,
                hideLabel: l10n.hidePassword,
                validator: validators.loginPassword,
                errorText: _fieldErrors['password'],
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _busy ? null : _submit(),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : Text(l10n.loginButton),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.loginNoAccount),
                  TextButton(
                    onPressed: () =>
                        context.go(widget.from == null ? AppRoutes.register : Uri(path: AppRoutes.register, queryParameters: {'from': widget.from}).toString()),
                    child: Text(l10n.loginRegisterLink),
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
