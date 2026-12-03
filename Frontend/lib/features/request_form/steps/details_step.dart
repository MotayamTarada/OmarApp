import 'package:flutter/material.dart';

import '../../../core/formatting.dart';
import '../../../core/l10n/l10n.dart';
import '../engine/answer_validation.dart';
import '../engine/date_field.dart';
import '../media/media_section.dart';
import '../request_form_controller.dart';
import 'step_widgets.dart';

/// Step 3: address, preferred date, description, photos/videos.
class DetailsStep extends StatelessWidget {
  const DetailsStep({super.key, required this.controller, required this.keyFor});

  final RequestFormController controller;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = controller;

    Widget field(
      String key,
      String label,
      String initial, {
      TextInputType? keyboard,
      Iterable<String>? autofill,
      int maxLength = 150,
    }) {
      return KeyedSubtree(
        key: keyFor(key),
        child: TextFormField(
          key: ValueKey('detail-$key'),
          initialValue: initial,
          keyboardType: keyboard,
          autofillHints: autofill,
          maxLength: maxLength,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: label,
            errorText: c.errorFor(key),
            counterText: '',
          ),
          onChanged: (v) => c.setDetail(key, v),
        ),
      );
    }

    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(title: l10n.formDetailsTitle),
        const SizedBox(height: 20),
        if (c.guest) ...[
          // Sent without an account: how BROVIAL reaches the customer.
          FormSection(
            key: const ValueKey('form-contact'),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.formContactTitle, style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(l10n.formContactHint, style: text.bodyMedium),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final first = field('first_name', l10n.fieldFirstName, c.firstName,
                          autofill: const [AutofillHints.givenName], maxLength: 100,);
                      final last = field('last_name', l10n.fieldLastName, c.lastName,
                          autofill: const [AutofillHints.familyName], maxLength: 100,);
                      return constraints.maxWidth >= 420
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [Expanded(child: first), const SizedBox(width: 12), Expanded(child: last)],
                            )
                          : Column(children: [first, const SizedBox(height: 16), last]);
                    },
                  ),
                  const SizedBox(height: 16),
                  field('email', l10n.fieldEmail, c.email,
                      keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email], maxLength: 190,),
                  const SizedBox(height: 16),
                  field('phone', l10n.formFieldPhone, c.phone,
                      keyboard: TextInputType.phone, autofill: const [AutofillHints.telephoneNumber], maxLength: 40,),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        FormSection(
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                field('street', l10n.formFieldStreet, c.street,
                    autofill: const [AutofillHints.streetAddressLine1],),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final zip = field('zip', l10n.formFieldZip, c.zip,
                        keyboard: TextInputType.number,
                        autofill: const [AutofillHints.postalCode],
                        maxLength: 5,);
                    final city = field('city', l10n.formFieldCity, c.city,
                        autofill: const [AutofillHints.addressCity], maxLength: 100,);
                    return constraints.maxWidth >= 420
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: zip),
                              const SizedBox(width: 12),
                              Expanded(flex: 2, child: city),
                            ],
                          )
                        : Column(children: [zip, const SizedBox(height: 16), city]);
                  },
                ),
                const SizedBox(height: 16),
                KeyedSubtree(
                  key: keyFor('preferred_date'),
                  child: DateField(
                    key: const ValueKey('detail-preferred_date'),
                    label: l10n.formFieldPreferredDate,
                    value: c.preferredDate,
                    errorText: c.errorFor('preferred_date'),
                    firstDate: today(),
                    lastDate: DateTime(today().year + 2, 12, 31),
                    onChanged: c.setPreferredDate,
                  ),
                ),
                const SizedBox(height: 16),
                KeyedSubtree(
                  key: keyFor('description'),
                  child: TextFormField(
                    key: const ValueKey('detail-description'),
                    initialValue: c.description,
                    minLines: 4,
                    maxLines: 10,
                    maxLength: AnswerLimits.textareaMax,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      labelText: l10n.formFieldDescription,
                      hintText: l10n.formDescriptionHint,
                      alignLabelWithHint: true,
                      errorText: c.errorFor('description'),
                      counterText: '',
                    ),
                    onChanged: (v) => c.setDetail('description', v),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        MediaSection(controller: c),
      ],
    );
  }
}
