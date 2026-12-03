import 'package:brovial/models/question.dart';
import 'package:brovial/models/service.dart';
import 'package:brovial/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  group('Service', () {
    test('parses API JSON', () {
      final s = Service.fromJson(FakeBackend.serviceJson(5));
      expect(s.id, 5);
      expect(s.name, 'Spachtelarbeiten Q1–Q4');
      expect(s.icon, 'construction');
      expect(s.questionCount, 3);
    });

    test('missing icon falls back to handyman', () {
      final s = Service.fromJson({'id': 1, 'name': 'X', 'slug': 'x', 'icon': null});
      expect(s.icon, 'handyman');
    });

    test('wrong types throw FormatException naming the field', () {
      expect(
        () => Service.fromJson({'id': 'abc', 'name': 'X', 'slug': 'x'}),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('"id"'))),
      );
    });
  });

  group('Question', () {
    test('parses choice, number with unit, and boolean questions', () {
      final questions = Question.listFromJson(FakeBackend.questionsJson(5));
      expect(questions, hasLength(3));

      final choice = questions[0];
      expect(choice.fieldType, FieldType.singleChoice);
      expect(choice.fieldType.isChoice, isTrue);
      expect(choice.isRequired, isTrue);
      expect(choice.options.map((o) => o.value), ['q1', 'q2', 'q3', 'q4']);

      final area = questions[1];
      expect(area.fieldType, FieldType.number);
      expect(area.unit, QuantityUnit.squareMeters);
      expect(area.category, QuestionCategory.quantity);
      expect(area.minValue, 0);
      expect(area.options, isEmpty);

      expect(questions[2].fieldType, FieldType.boolean);
    });

    test('all seven API field types are known', () {
      for (final type in [
        'single_choice', 'multi_choice', 'number', 'text', 'textarea', 'boolean', 'date',
      ]) {
        expect(FieldType.tryParse(type), isNotNull, reason: type);
      }
    });

    test('all three units are known', () {
      expect(QuantityUnit.tryParse('m2'), QuantityUnit.squareMeters);
      expect(QuantityUnit.tryParse('m'), QuantityUnit.meters);
      expect(QuantityUnit.tryParse('stueck'), QuantityUnit.pieces);
    });

    test('unknown future field types are skipped, not fatal', () {
      final list = Question.listFromJson([
        ...FakeBackend.questionsJson(1),
        {
          'id': 999, 'service_id': 1, 'label': 'Neu', 'field_type': 'signature',
          'options': <Object>[],
        },
      ]);
      expect(list.map((q) => q.id), [100, 101]);
    });
  });

  group('User', () {
    test('parses roles and builds the address', () {
      final admin = User.fromJson(FakeBackend.userJson('admin'));
      expect(admin.role, UserRole.admin);
      expect(admin.isAdmin, isTrue);

      final customer = User.fromJson(FakeBackend.userJson('customer'));
      expect(customer.role, UserRole.customer);
      expect(customer.fullName, 'Max Mustermann');
      expect(customer.address, 'Beispielweg 12, 10437 Berlin');
    });

    test('unknown role is treated as customer (least privilege)', () {
      expect(UserRole.fromJson('superuser'), UserRole.customer);
    });

    test('RegistrationData leaves out empty optional fields and trims', () {
      const data = RegistrationData(
        firstName: ' Erika ',
        lastName: 'Musterfrau',
        email: ' erika@example.de ',
        password: ' Geheim123 ',
        phone: '  ',
        zip: '10115',
      );
      expect(data.toJson(), {
        'first_name': 'Erika',
        'last_name': 'Musterfrau',
        'email': 'erika@example.de',
        'password': ' Geheim123 ', // passwords are never trimmed
        'zip': '10115',
      });
    });
  });
}
