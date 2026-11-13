import 'package:flutter_test/flutter_test.dart';
import 'package:starly_fit/core/utils/body_math.dart';
import 'package:starly_fit/core/utils/pin_generator.dart';
import 'package:starly_fit/features/auth/data/models/app_user.dart';
import 'package:starly_fit/features/auth/data/models/user_role.dart';
import 'package:starly_fit/features/requests/data/models/app_request.dart';
import 'package:starly_fit/features/requests/data/models/request_policy.dart';

void main() {
  AppRequest offDay(RequestStatus status) => AppRequest(
        id: 'r1',
        type: RequestType.offDayBooking,
        status: status,
        branchId: 'b1',
        createdById: 'member',
        createdByName: 'Member',
        createdByRole: 'client',
        createdAt: DateTime(2030),
        trainerId: 't1',
      );

  const trainer = AppUser(uid: 't1', role: UserRole.trainer, name: 'T', branchId: 'b1');
  const assistant = AppUser(uid: 'a1', role: UserRole.assistant, name: 'A', branchId: 'b1');
  const fullAssistant = AppUser(
    uid: 'a2',
    role: UserRole.assistant,
    name: 'A2',
    branchId: 'b1',
    permissions: AssistantPermissions(finalApproveOffDay: true),
  );
  const manager = AppUser(uid: 'm1', role: UserRole.fitnessManager, name: 'M', branchId: 'b1');
  const otherManager =
      AppUser(uid: 'm2', role: UserRole.fitnessManager, name: 'M2', branchId: 'b2');

  test('off-day chain: trainer -> assistant -> manager', () {
    final r = offDay(RequestStatus.pendingTrainer);
    expect(RequestPolicy.canAct(r, trainer), isTrue);
    expect(RequestPolicy.canAct(r, assistant), isFalse);
    expect(RequestPolicy.next(r, trainer, approve: true), RequestStatus.pendingAssistant);

    final r2 = offDay(RequestStatus.pendingAssistant);
    expect(RequestPolicy.next(r2, assistant, approve: true), RequestStatus.pendingManager);
    expect(RequestPolicy.next(r2, fullAssistant, approve: true), RequestStatus.approved);

    final r3 = offDay(RequestStatus.pendingManager);
    expect(RequestPolicy.canAct(r3, manager), isTrue);
    expect(RequestPolicy.canAct(r3, otherManager), isFalse);
    expect(RequestPolicy.next(r3, manager, approve: false), RequestStatus.rejected);
  });

  test('leave entry stage depends on role', () {
    expect(RequestPolicy.leaveEntry(UserRole.trainer), RequestStatus.pendingAssistant);
    expect(RequestPolicy.leaveEntry(UserRole.assistant), RequestStatus.pendingManager);
    expect(RequestPolicy.leaveEntry(UserRole.fitnessManager), RequestStatus.pendingDirector);
  });

  test('PIN is 6 digits and not trivial', () {
    for (var i = 0; i < 200; i++) {
      final pin = PinGenerator.generate();
      expect(pin, matches(RegExp(r'^\d{6}$')));
      expect(pin.split('').toSet().length, greaterThan(1));
      expect('0123456789'.contains(pin), isFalse);
    }
  });

  test('BMI', () {
    expect(BodyMath.bmi(weightKg: 80, heightCm: 180), 24.7);
    expect(BodyMath.bmiCategory(24.7), 'Normal');
    expect(BodyMath.bmi(weightKg: null, heightCm: 180), isNull);
  });
}
