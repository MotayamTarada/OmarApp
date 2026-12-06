import 'package:flutter/material.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/status_views.dart';
import '../../../models/question.dart';
import '../../../models/service.dart';
import '../../catalog/widgets/service_card.dart';
import '../engine/answer_validation.dart';
import '../engine/question_field.dart';
import '../request_form_controller.dart';
import 'step_widgets.dart';

/// Step 2: one section per selected service with its dynamic questions,
/// grouped into Allgemein / Mengen / Material.
class QuestionsStep extends StatelessWidget {
  const QuestionsStep({super.key, required this.controller, required this.keyFor});

  final RequestFormController controller;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(title: l10n.formQuestionsTitle, hint: l10n.formQuestionsHint),
        const SizedBox(height: 20),
        for (final service in controller.selectedServices) ...[
          _ServiceQuestions(
            key: keyFor('service.${service.id}'),
            controller: controller,
            service: service,
            keyFor: keyFor,
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _ServiceQuestions extends StatelessWidget {
  const _ServiceQuestions({
    super.key,
    required this.controller,
    required this.service,
    required this.keyFor,
  });

  final RequestFormController controller;
  final Service service;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final load = controller.questionsLoad(service.id);
    final serviceError = controller.errorFor('service.${service.id}');

    Widget content;
    if (load == null || load.isLoading) {
      content = const LoadingView();
    } else if (load.error != null) {
      content = ErrorView(
        title: l10n.formQuestionsLoadError(service.name),
        details: describeError(l10n, load.error!),
        onRetry: () => controller.retryQuestions(service.id),
      );
    } else {
      content = _QuestionList(
        controller: controller,
        serviceId: service.id,
        questions: load.questions!,
        keyFor: keyFor,
      );
    }

    return FormSection(
      leading: ServiceIconTile(icon: service.icon, size: 36),
      title: service.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (serviceError != null && load?.questions == null) ...[
            Text(serviceError, style: TextStyle(color: context.palette.error)),
            const SizedBox(height: 8),
          ],
          content,
          const SizedBox(height: 8),
          KeyedSubtree(
            key: keyFor('service.${service.id}.note'),
            child: TextFormField(
              key: ValueKey('note-${service.id}'),
              initialValue: controller.note(service.id),
              maxLength: AnswerLimits.noteMax,
              decoration: InputDecoration(
                labelText: l10n.formServiceNote,
                errorText: controller.errorFor('service.${service.id}.note'),
                counterText: '',
              ),
              onChanged: (v) => controller.setNote(service.id, v),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionList extends StatelessWidget {
  const _QuestionList({
    required this.controller,
    required this.serviceId,
    required this.questions,
    required this.keyFor,
  });

  final RequestFormController controller;
  final int serviceId;
  final List<Question> questions;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final groups = [
      (QuestionCategory.general, l10n.formCategoryGeneral),
      (QuestionCategory.quantity, l10n.formCategoryQuantity),
      (QuestionCategory.material, l10n.formCategoryMaterial),
    ]
        .map((g) => (g.$2, questions.where((q) => q.category == g.$1).toList()))
        .where((g) => g.$2.isNotEmpty)
        .toList();
    final showHeadings = groups.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (heading, items) in groups) ...[
          if (showHeadings)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                heading.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.palette.textMuted,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          for (final q in items)
            Padding(
              key: keyFor(RequestFormController.questionKey(serviceId, q.id)),
              padding: const EdgeInsets.only(bottom: 24),
              child: QuestionField(
                key: ValueKey('question-$serviceId-${q.id}'),
                question: q,
                answer: controller.answer(serviceId, q.id),
                errorText: controller.errorFor(RequestFormController.questionKey(serviceId, q.id)),
                onChanged: (a) => controller.setAnswer(serviceId, q.id, a),
              ),
            ),
        ],
      ],
    );
  }
}
