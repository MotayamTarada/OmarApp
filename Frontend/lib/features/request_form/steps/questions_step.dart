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

/// Step 2: render each selected trade and its questions in catalog order.
class QuestionsStep extends StatelessWidget {
  const QuestionsStep({super.key, required this.controller, required this.keyFor});

  final RequestFormController controller;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final german = Localizations.localeOf(context).languageCode == 'de';
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.selectedServices.length > 1) ...[
          Text(l10n.formQuestionsTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
        ],
        for (final service in controller.selectedServices) ...[
          _ServiceQuestions(
            key: keyFor('service.${service.id}'),
            controller: controller,
            service: service,
            keyFor: keyFor,
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified_user_outlined, size: 16, color: p.onAccentSoft),
              const SizedBox(width: 8),
              Flexible(child: Text(german ? 'Kostenlos & unverbindlich' : 'Free & no obligation',
                  textAlign: TextAlign.center, style: TextStyle(color: p.onAccentSoft))),
            ],
          ),
        ),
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
        title: l10n.formQuestionsLoadError(service.displayName),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          Row(
            children: [
              ServiceIconTile(icon: service.icon, size: 36),
              const SizedBox(width: 8),
              Expanded(child: Text(service.displayName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20))),
            ],
          ),
          if (service.shortDescription case final description?) ...[
            const SizedBox(height: 10),
            Text(description, style: TextStyle(color: context.palette.textMuted)),
          ],
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, q) in questions.indexed) ...[
          if (index > 0) ...[const Divider(height: 32)],
          Padding(
            key: keyFor(RequestFormController.questionKey(serviceId, q.id)),
            padding: const EdgeInsets.only(bottom: 8),
            child: QuestionField(
              key: ValueKey('question-$serviceId-${q.id}'),
              question: q,
              answer: controller.answer(serviceId, q.id),
              errorText: controller.errorFor(RequestFormController.questionKey(serviceId, q.id)),
              onChanged: (answer) => controller.setAnswer(serviceId, q.id, answer),
            ),
          ),
        ],
      ],
    );
  }
}
