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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(title: l10n.formDetailsTitle),
        const SizedBox(height: 20),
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
