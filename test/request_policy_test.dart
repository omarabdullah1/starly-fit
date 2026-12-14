import 'package:flutter_test/flutter_test.dart';
import 'package:starly_fit/core/utils/auth_identifier.dart';
import 'package:starly_fit/core/utils/body_math.dart';
import 'package:starly_fit/core/utils/qr_payload.dart';
import 'package:starly_fit/features/auth/data/models/app_user.dart';
import 'package:starly_fit/features/auth/data/models/user_role.dart';
import 'package:starly_fit/features/clients/data/models/client.dart';
import 'package:starly_fit/features/clients/data/models/subscription_package.dart';
import 'package:starly_fit/features/reports/data/models/report_data.dart';
import 'package:starly_fit/features/reports/data/services/pdf_report_builder.dart';
import 'package:starly_fit/features/requests/data/models/app_request.dart';
import 'package:starly_fit/features/requests/data/models/request_policy.dart';
import 'package:starly_fit/features/targets/data/models/branch_target.dart';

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
    permissions: AssistantPermissions(
      finalApproveOffDay: true,
      approveMemberTransfer: true,
      transferAuthFrom: '2030-01-01',
      transferAuthTo: '2030-01-10',
    ),
  );
  const manager = AppUser(uid: 'm1', role: UserRole.fitnessManager, name: 'M', branchId: 'b1');
  const otherManager = AppUser(
    uid: 'm2',
    role: UserRole.fitnessManager,
    name: 'M2',
    branchId: 'b2',
  );
  const director = AppUser(uid: 'd1', role: UserRole.fitnessDirector, name: 'D');

  test('off-day chain: trainer -> cover -> manager (or permitted assistant)', () {
    const cover = AppUser(uid: 'c1', role: UserRole.trainer, name: 'C', branchId: 'b1');
    final r = offDay(RequestStatus.pendingTrainer);
    expect(RequestPolicy.canAct(r, trainer), isTrue);
    expect(RequestPolicy.canAct(r, assistant), isFalse);
    expect(RequestPolicy.next(r, trainer, approve: true), RequestStatus.pendingCover);
    expect(RequestPolicy.next(r, trainer, approve: false), RequestStatus.rejected);

    final rc = AppRequest(
      id: 'r2',
      type: RequestType.offDayBooking,
      status: RequestStatus.pendingCover,
      branchId: 'b1',
      createdById: 'member',
      createdByName: 'Member',
      createdByRole: 'client',
      createdAt: DateTime(2030),
      trainerId: 't1',
      coverTrainerId: 'c1',
    );
    expect(RequestPolicy.canAct(rc, cover), isTrue);
    expect(RequestPolicy.canAct(rc, trainer), isFalse);
    expect(RequestPolicy.next(rc, cover, approve: true), RequestStatus.pendingManager);
    expect(RequestPolicy.next(rc, cover, approve: false), RequestStatus.pendingTrainer);

    final rm = offDay(RequestStatus.pendingManager);
    expect(RequestPolicy.canAct(rm, manager), isTrue);
    expect(RequestPolicy.canAct(rm, otherManager), isFalse);
    expect(RequestPolicy.canAct(rm, assistant), isFalse);
    expect(RequestPolicy.canAct(rm, fullAssistant), isTrue);
    expect(RequestPolicy.next(rm, manager, approve: true), RequestStatus.approved);
    expect(RequestPolicy.next(rm, manager, approve: false), RequestStatus.rejected);
  });

  test('member confirms or declines joining a group', () {
    const member = AppUser(uid: 'member', role: UserRole.client, name: 'Mem');
    final r = offDay(RequestStatus.pendingMember);
    expect(RequestPolicy.canAct(r, member), isTrue);
    expect(RequestPolicy.canAct(r, trainer), isFalse);
    expect(RequestPolicy.next(r, member, approve: true), RequestStatus.pendingCover);
    expect(RequestPolicy.next(r, member, approve: false), RequestStatus.cancelled);
  });

  test('leave entry stage depends on role', () {
    expect(RequestPolicy.leaveEntry(UserRole.trainer), RequestStatus.pendingAssistant);
    expect(RequestPolicy.leaveEntry(UserRole.assistant), RequestStatus.pendingManager);
    expect(RequestPolicy.leaveEntry(UserRole.fitnessManager), RequestStatus.pendingDirector);
  });

  test('only Director can convert InstaPay renewal to Cash', () {
    final renewal = AppRequest(
      id: 'ren1',
      type: RequestType.subscriptionRenewal,
      status: RequestStatus.pendingTrainer,
      branchId: 'b1',
      createdById: 'member',
      createdByName: 'Mem',
      createdByRole: 'client',
      createdAt: DateTime(2030),
      trainerId: 't1',
      paymentMethod: 'instapay',
      packageSessions: 8,
    );
    expect(RequestPolicy.canConvertInstaPayToCash(renewal, trainer), isFalse);
    expect(RequestPolicy.canConvertInstaPayToCash(renewal, manager), isFalse);
    expect(RequestPolicy.canConvertInstaPayToCash(renewal, director), isTrue);
    expect(RequestPolicy.canAct(renewal, trainer), isTrue);
  });

  test('15% discount unlock is Director-only', () {
    final req = AppRequest(
      id: 'disc1',
      type: RequestType.discountUnlock,
      status: RequestStatus.pendingDirector,
      branchId: 'b1',
      createdById: 't1',
      createdByName: 'T',
      createdByRole: 'trainer',
      createdAt: DateTime(2030),
      trainerId: 't1',
    );
    expect(RequestPolicy.canAct(req, manager), isFalse);
    expect(RequestPolicy.canAct(req, assistant), isFalse);
    expect(RequestPolicy.canAct(req, director), isTrue);
  });

  test('member transfer respects assistant date-bounded authority', () {
    final transfer = AppRequest(
      id: 'tr1',
      type: RequestType.clientTransfer,
      status: RequestStatus.pendingManager,
      branchId: 'b1',
      createdById: 't1',
      createdByName: 'T',
      createdByRole: 'trainer',
      createdAt: DateTime(2030),
      trainerId: 't1',
      toTrainerId: 'c1',
      reason: 'Schedule mismatch',
    );
    expect(RequestPolicy.canAct(transfer, manager), isTrue);
    expect(RequestPolicy.canAct(transfer, assistant), isFalse);
    expect(RequestPolicy.canAct(transfer, fullAssistant, now: DateTime(2030, 1, 5)), isTrue);
    expect(RequestPolicy.canAct(transfer, fullAssistant, now: DateTime(2030, 1, 15)), isFalse);
  });

  test('shift ranges & package pricing/discounts & QR payloads', () {
    expect(ShiftType.morning.minHour, 6);
    expect(ShiftType.morning.maxHour, 15);
    expect(ShiftType.evening1.minHour, 11);
    expect(ShiftType.evening1.maxHour, 20);
    expect(ShiftType.evening2.minHour, 15);
    expect(ShiftType.evening2.maxHour, 24);

    const cfg = GymAppConfig();
    expect(kPackageSessions, [1, 4, 8, 12, 24]);
    expect(PaymentMethod.values, [PaymentMethod.cash, PaymentMethod.instapay]);
    expect(PaymentMethod.instapay.isAvailable, isTrue);
    expect(GymAppConfig.discounted(cfg.priceFor(8, TrainingType.oneToOne), 15), 2040);

    final coachQr = QrPayload.coachJoin(trainerId: 't1', branchId: 'b1');
    expect(QrPayload.parseCoachJoin(coachQr), (trainerId: 't1', branchId: 'b1', trainerName: null));
    final memberQr = QrPayload.memberPass('c99');
    expect(QrPayload.parseMemberPass(memberQr), 'c99');
    final crewQr = QrPayload.crewJoin(
      branchId: 'b1',
      inviterId: 'm1',
      branchName: 'Main',
      inviterName: 'Manager',
    );
    expect(QrPayload.parseCrewJoin(crewQr), (
      branchId: 'b1',
      inviterId: 'm1',
      branchName: 'Main',
      inviterName: 'Manager',
    ));
  });

  test('BMI', () {
    expect(BodyMath.bmi(weightKg: 80, heightCm: 180), 24.7);
    expect(BodyMath.bmiCategory(24.7), 'Normal');
    expect(BodyMath.bmi(weightKg: null, heightCm: 180), isNull);
  });

  test('coach_join two-stage flow: request -> accept -> member payment -> confirm', () {
    const member = AppUser(uid: 'member', role: UserRole.client, name: 'Mem');

    final stage1 = AppRequest(
      id: 'cj1',
      type: RequestType.coachJoin,
      status: RequestStatus.pendingTrainer,
      branchId: 'b1',
      createdById: 'member',
      createdByName: 'Mem',
      createdByRole: 'client',
      createdAt: DateTime(2030),
      trainerId: 't1',
      trainerName: 'T',
      clientId: 'c1',
      coachAccepted: false,
    );
    expect(RequestPolicy.canAct(stage1, trainer), isTrue);
    expect(RequestPolicy.canAct(stage1, member), isFalse);
    expect(RequestPolicy.next(stage1, trainer, approve: true), RequestStatus.pendingMember);
    expect(RequestPolicy.next(stage1, trainer, approve: false), RequestStatus.rejected);

    final accepted = AppRequest(
      id: 'cj1',
      type: RequestType.coachJoin,
      status: RequestStatus.pendingMember,
      branchId: 'b1',
      createdById: 'member',
      createdByName: 'Mem',
      createdByRole: 'client',
      createdAt: DateTime(2030),
      trainerId: 't1',
      trainerName: 'T',
      clientId: 'c1',
      coachAccepted: true,
      packageSessions: 8,
      packagePrice: 2400,
    );
    expect(accepted.statusBadgeLabel, 'Accepted');
    expect(RequestPolicy.canAct(accepted, member), isTrue);
    expect(RequestPolicy.canAct(accepted, trainer), isFalse);
    expect(RequestPolicy.next(accepted, member, approve: true), RequestStatus.pendingTrainer);

    final paid = AppRequest(
      id: 'cj1',
      type: RequestType.coachJoin,
      status: RequestStatus.pendingTrainer,
      branchId: 'b1',
      createdById: 'member',
      createdByName: 'Mem',
      createdByRole: 'client',
      createdAt: DateTime(2030),
      trainerId: 't1',
      trainerName: 'T',
      clientId: 'c1',
      coachAccepted: true,
      paymentMethod: 'instapay',
      packageSessions: 8,
      packagePrice: 2400,
    );
    expect(paid.statusBadgeLabel, 'Confirm Payment');
    expect(RequestPolicy.canAct(paid, trainer), isTrue);
    expect(RequestPolicy.canConvertInstaPayToCash(paid, director), isTrue);
    expect(RequestPolicy.canConvertInstaPayToCash(paid, trainer), isFalse);
    expect(RequestPolicy.next(paid, trainer, approve: true), RequestStatus.approved);
  });

  test('multi-coach Client helpers resolve plans and booking per trainer', () {
    final c = Client(
      id: 'c1',
      name: 'Omar',
      phone: '01000000000',
      trainerId: 't1',
      trainerName: 'Coach 1',
      branchId: 'b1',
      trainerIds: const ['t1', 't2'],
      coachPlans: const {
        't1': CoachSubscription(
          trainerId: 't1',
          trainerName: 'Coach 1',
          packageSessions: 8,
          remainingSessions: 3,
        ),
        't2': CoachSubscription(
          trainerId: 't2',
          trainerName: 'Coach 2',
          packageSessions: 12,
          remainingSessions: 0,
        ),
      },
    );
    expect(c.allTrainerIds, ['t1', 't2']);
    expect(c.planFor('t1')?.remainingSessions, 3);
    expect(c.planFor('t2')?.remainingSessions, 0);
    expect(c.canBookWith('t1'), isTrue);
    expect(c.canBookWith('t2'), isFalse);
    expect(c.canBookWith('t3'), isFalse);
  });

  test('AssistantPermissions.distributeTargets & BranchTarget pending/events', () {
    const perm = AssistantPermissions(distributeTargets: true);
    expect(AssistantPermissions.fromMap(perm.toMap()).distributeTargets, isTrue);

    final target = BranchTarget.fromMap('b1_2026_12', {
      'branchId': 'b1',
      'branchName': 'Main',
      'year': 2026,
      'month': 12,
      'totalTarget': 50000,
      'distributionStatus': 'pending_manager',
      'pendingTrainerTargets': {'t1': 30000, 'a1': 20000},
      'pendingById': 'a1',
      'pendingByName': 'Asst',
      'events': [
        {
          'action': 'branch_target',
          'summary': 'Director set 50000 EGP',
          'actorId': 'd1',
          'actorName': 'Dir',
          'actorRole': 'Fitness Director',
          'at': DateTime(2026, 12, 1),
        },
        {
          'action': 'revenue',
          'summary': 'Coach Ali +2400 EGP',
          'actorId': 't1',
          'actorName': 'Coach Ali',
          'actorRole': 'Coach',
          'subjectId': 't1',
          'amount': 2400,
          'at': DateTime(2026, 12, 2),
        },
      ],
    });
    expect(target.hasPendingDistribution, isTrue);
    expect(target.pendingDistributedTotal, 50000);
    expect(target.pendingTargetFor('a1'), 20000);
    expect(target.events.length, 2);
    expect(target.eventsFor('t1').length, 2);
    expect(target.eventsFor('a1').length, 1);
  });

  test('AuthIdentifier resolves short demo usernames and full emails/phones', () {
    expect(AuthIdentifier.resolveCrewEmail('ptd'), 'ptd@gymics.demo');
    expect(AuthIdentifier.resolveCrewEmail('FM'), 'fm@gymics.demo');
    expect(AuthIdentifier.resolveCrewEmail('am'), 'am@gymics.demo');
    expect(AuthIdentifier.resolveCrewEmail('cpt'), 'cpt@gymics.demo');
    expect(AuthIdentifier.resolveCrewEmail('coach@gym.com'), 'coach@gym.com');

    expect(
      AuthIdentifier.resolveMemberEmail('mem'),
      'm01000000001@members.gymanagy.app',
    );
    expect(
      AuthIdentifier.resolveMemberEmail('01012345678'),
      'm01012345678@members.gymanagy.app',
    );
  });

  test('coach_onboarding requires Manager or Director approval', () {
    final req = AppRequest(
      id: 'co1',
      type: RequestType.coachOnboarding,
      status: RequestStatus.pendingManager,
      branchId: 'b1',
      createdById: 'new_coach',
      createdByName: 'New Coach',
      createdByRole: 'trainer',
      createdAt: DateTime(2030),
      targetUserId: 'new_coach',
      targetUserName: 'New Coach',
      requestedShift: 'morning',
      requestedStartHour: 6,
      requestedEndHour: 15,
    );
    expect(RequestPolicy.canAct(req, manager), isTrue);
    expect(RequestPolicy.canAct(req, director), isTrue);
    expect(RequestPolicy.canAct(req, otherManager), isFalse);
    expect(RequestPolicy.canAct(req, assistant), isFalse);
    expect(RequestPolicy.canAct(req, fullAssistant), isFalse);
    expect(RequestPolicy.next(req, manager, approve: true), RequestStatus.approved);
    expect(RequestPolicy.next(req, manager, approve: false), RequestStatus.rejected);
    expect(RequestPolicy.stages(req), ['Requested', 'Manager', 'Active']);
  });

  test('PdfReportBuilder generates valid PDF bytes', () async {
    final data = DirectorReportData(
      filter: const DirectorReportFilter(year: 2026, month: 12),
      scopeLabel: 'All Branches',
      generatedAt: DateTime(2026, 12, 14, 12, 0),
      generatedBy: 'PT Director',
      branches: const [
        BranchReportSummary(
          branchId: 'b1',
          branchName: 'Main Branch',
          targetAmount: 50000,
          achievedAmount: 32000,
          cashTotal: 20000,
          cashCount: 8,
          instapayTotal: 12000,
          instapayCount: 5,
          activeCoaches: 4,
          completedSessions: 45,
          attendedSlots: 52,
        ),
      ],
      coaches: const [
        CoachReportRow(
          uid: 't1',
          name: 'Coach Ali',
          branchId: 'b1',
          branchName: 'Main Branch',
          roleLabel: 'Trainer',
          active: true,
          targetAmount: 25000,
          achievedAmount: 18000,
          cashTotal: 12000,
          instapayTotal: 6000,
          offAndLeaveDays: 2,
          breaksCount: 10,
          breakMinutes: 200,
          completedSessions: 25,
          oneToOneSessions: 20,
          groupSessions: 5,
          attendedSlots: 30,
        ),
      ],
    );

    final bytes = await PdfReportBuilder.build(data, loadGoogleFonts: false);
    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
