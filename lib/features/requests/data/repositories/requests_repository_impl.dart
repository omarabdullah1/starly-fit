import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_config.dart';
import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../breaks/data/models/break_record.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../models/app_request.dart';
import '../models/request_policy.dart';
import 'requests_repository.dart';

/// Supabase-backed approval workflow repository.
class RequestsRepositoryImpl implements RequestsRepository {
  RequestsRepositoryImpl({
    TargetsRepository? targets,
    SupabaseClient? client,
  }) : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  List<AppRequest> _filterAndSort(Iterable<AppRequest> list, AppUser user) {
    final matched = list.where((r) {
      if (r.createdById == user.uid) return true;
      if (r.participantIds.contains(user.uid)) return true;
      return switch (user.role) {
        UserRole.client => false,
        UserRole.trainer => r.trainerId == user.uid,
        UserRole.assistant || UserRole.fitnessManager =>
          r.branchId == (user.branchId ?? '-'),
        UserRole.fitnessDirector => true,
      };
    });
    final unique = {for (final r in matched) r.id: r}.values.toList();
    unique.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return unique;
  }

  @override
  Stream<List<AppRequest>> watchFor(AppUser user) => _sb
      .from(SupabaseTables.requests)
      .stream(primaryKey: ['id'])
      .map((rows) => _filterAndSort(rows.map(AppRequest.fromRow), user));

  RequestEvent _event(AppUser actor, String action, [String? note]) =>
      RequestEvent(
        byId: actor.uid,
        byName: actor.name,
        role: actor.role.label,
        action: action,
        at: DateTime.now(),
        note: (note == null || note.trim().isEmpty) ? null : note.trim(),
      );

  Future<String> _uploadReceipt(String folderId, Uint8List bytes) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = '$folderId/$ts.jpg';
    await _sb.storage.from(SupabaseConfig.receiptsBucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
        );
    return _sb.storage.from(SupabaseConfig.receiptsBucket).getPublicUrl(path);
  }

  @override
  Future<Result<void>> createOffDayRequest({
    required AppUser trainer,
    required Client client,
    required AppUser actor,
    required String dayKey,
    required int hour,
    required TrainingType type,
    String? note,
  }) =>
      guard(() async {
        final dup = await _sb
            .from(SupabaseTables.requests)
            .select()
            .eq('created_by_id', actor.uid)
            .eq('day_key', dayKey);
        final pendingSame = List<Map<String, dynamic>>.from(dup)
            .map(AppRequest.fromRow)
            .any((r) => r.hour == hour && r.status.isPending);
        if (pendingSame) {
          throw Exception('You already requested this hour.');
        }

        final request = AppRequest(
          id: '',
          type: RequestType.offDayBooking,
          status: RequestStatus.pendingTrainer,
          branchId: client.branchId,
          createdById: actor.uid,
          createdByName: client.name,
          createdByRole: actor.role.key,
          createdAt: DateTime.now(),
          trainerId: trainer.uid,
          trainerName: trainer.name,
          clientId: client.id,
          clientName: client.name,
          dayKey: dayKey,
          hour: hour,
          sessionType:
              (client.planFor(trainer.uid)?.trainingType ?? client.trainingType) ==
                      TrainingType.group
                  ? TrainingType.group.key
                  : type.key,
          reason: note,
          history: [_event(actor, 'Requested', note)],
          participantIds: [actor.uid, trainer.uid],
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
      });

  @override
  Future<Result<void>> createLeaveRequest({
    required AppUser actor,
    required String fromDay,
    required String toDay,
    String? reason,
    AppUser? breakApprover,
  }) =>
      guard(() async {
        if (toDay.compareTo(fromDay) < 0) {
          throw Exception('End date must be after start date.');
        }
        if (breakApprover != null &&
            actor.role.isAssistant &&
            !actor.permissions.delegateBreakApprover) {
          throw Exception(
            'Your manager has not allowed you to appoint break approvers.',
          );
        }
        final request = AppRequest(
          id: '',
          type: RequestType.leave,
          status: RequestPolicy.leaveEntry(actor.role),
          branchId: actor.branchId ?? '',
          createdById: actor.uid,
          createdByName: actor.name,
          createdByRole: actor.role.key,
          createdAt: DateTime.now(),
          fromDay: fromDay,
          toDay: toDay,
          reason: reason,
          breakApproverId: breakApprover?.uid,
          breakApproverName: breakApprover?.name,
          history: [_event(actor, 'Requested', reason)],
          participantIds: [actor.uid],
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
      });

  @override
  Future<Result<void>> createCoachJoinRequest({
    required AppUser trainer,
    required Client client,
    required AppUser actor,
    required TrainingType trainingType,
    String? note,
  }) =>
      guard(() async {
        final existing = await _sb
            .from(SupabaseTables.requests)
            .select()
            .eq('created_by_id', actor.uid)
            .eq('trainer_id', trainer.uid);
        final hasPending = List<Map<String, dynamic>>.from(existing)
            .map(AppRequest.fromRow)
            .any((r) => r.type == RequestType.coachJoin && r.status.isPending);
        if (hasPending) {
          throw Exception(
            'You already have a pending join request with ${trainer.name}.',
          );
        }

        final existingPlan = client.planFor(trainer.uid);
        if (existingPlan != null &&
            existingPlan.subscriptionStatus == SubscriptionStatus.active &&
            existingPlan.remainingSessions > 0) {
          throw Exception('You already have an active plan with ${trainer.name}.');
        }

        final request = AppRequest(
          id: '',
          type: RequestType.coachJoin,
          status: RequestStatus.pendingTrainer,
          branchId: trainer.branchId ?? client.branchId,
          createdById: actor.uid,
          createdByName: client.name,
          createdByRole: actor.role.key,
          createdAt: DateTime.now(),
          trainerId: trainer.uid,
          trainerName: trainer.name,
          clientId: client.id,
          clientName: client.name,
          sessionType: trainingType.key,
          coachAccepted: false,
          reason: note,
          history: [_event(actor, 'Requested to join ${trainer.name}', note)],
          participantIds: [actor.uid, trainer.uid],
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
      });

  @override
  Future<Result<void>> submitJoinPayment({
    required AppRequest request,
    required AppUser actor,
    required PaymentMethod paymentMethod,
    Uint8List? receiptBytes,
  }) =>
      guard(() async {
        if (request.type != RequestType.coachJoin ||
            request.status != RequestStatus.pendingMember ||
            !request.coachAccepted) {
          throw Exception(
            'This join request is not awaiting payment selection.',
          );
        }
        if (request.createdById != actor.uid) {
          throw Exception('Only the member can select the payment method.');
        }
        if (!paymentMethod.isAvailable) {
          throw Exception('${paymentMethod.label} is unavailable right now.');
        }
        if (paymentMethod == PaymentMethod.instapay && receiptBytes == null) {
          throw Exception('Please upload your InstaPay transfer screenshot.');
        }

        String? receiptUrl;
        if (paymentMethod == PaymentMethod.instapay && receiptBytes != null) {
          receiptUrl = await _uploadReceipt(
            request.clientId ?? actor.uid,
            receiptBytes,
          );
        }

        await _sb
            .from(SupabaseTables.requests)
            .update(
              _update(
                request,
                actor,
                RequestStatus.pendingTrainer,
                'Selected ${paymentMethod.label} payment',
                null,
                extra: {
                  'payment_method': paymentMethod.key,
                  'receipt_url': ?receiptUrl,
                },
              ),
            )
            .eq('id', request.id);
      });

  @override
  Future<Result<void>> createRenewalRequest({
    required Client client,
    required AppUser actor,
    required int packageSessions,
    required double packagePrice,
    required PaymentMethod paymentMethod,
    String? trainerId,
    String? trainerName,
    Uint8List? receiptBytes,
    String? note,
  }) =>
      guard(() async {
        if (!paymentMethod.isAvailable) {
          throw Exception('${paymentMethod.label} is currently unavailable.');
        }
        if (paymentMethod == PaymentMethod.instapay && receiptBytes == null) {
          throw Exception('Please upload your InstaPay transfer screenshot.');
        }

        final targetTrainerId = (trainerId ?? client.trainerId).trim();
        if (targetTrainerId.isEmpty) {
          throw Exception('Pick a coach to renew with.');
        }
        final existingPlan = client.planFor(targetTrainerId);
        final targetTrainerName =
            trainerName ?? existingPlan?.trainerName ?? client.trainerName;
        final targetTrainingType =
            existingPlan?.trainingType ?? client.trainingType;

        String? receiptUrl;
        if (paymentMethod == PaymentMethod.instapay && receiptBytes != null) {
          receiptUrl = await _uploadReceipt(client.id, receiptBytes);
        }

        final request = AppRequest(
          id: '',
          type: RequestType.subscriptionRenewal,
          status: RequestStatus.pendingTrainer,
          branchId: client.branchId,
          createdById: actor.uid,
          createdByName: client.name,
          createdByRole: actor.role.key,
          createdAt: DateTime.now(),
          trainerId: targetTrainerId,
          trainerName: targetTrainerName,
          clientId: client.id,
          clientName: client.name,
          sessionType: targetTrainingType.key,
          packageSessions: packageSessions,
          packagePrice: packagePrice,
          discountPct: 0,
          finalAmount: packagePrice,
          paymentMethod: paymentMethod.key,
          receiptUrl: receiptUrl,
          reason: note,
          history: [
            _event(actor, 'Requested renewal (${paymentMethod.label})', note),
          ],
          participantIds: [actor.uid, targetTrainerId],
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
      });

  @override
  Future<Result<void>> createDiscountUnlockRequest({
    required AppUser trainer,
    Client? client,
    String? reason,
  }) =>
      guard(() async {
        if (trainer.discount15Unlocked) {
          throw Exception('15% discount is already unlocked for you.');
        }
        final request = AppRequest(
          id: '',
          type: RequestType.discountUnlock,
          status: RequestStatus.pendingDirector,
          branchId: trainer.branchId ?? '',
          createdById: trainer.uid,
          createdByName: trainer.name,
          createdByRole: trainer.role.key,
          createdAt: DateTime.now(),
          trainerId: trainer.uid,
          trainerName: trainer.name,
          clientId: client?.id,
          clientName: client?.name,
          reason: reason?.trim().isEmpty == true
              ? 'Requesting 15% discount permission'
              : reason,
          history: [_event(trainer, 'Requested 15% discount unlock', reason)],
          participantIds: [trainer.uid],
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
      });

  @override
  Future<Result<void>> createClientTransferRequest({
    required Client client,
    required AppUser fromTrainer,
    required AppUser toTrainer,
    required AppUser actor,
    required bool permanent,
    String? fromDay,
    String? toDay,
    required String reason,
  }) =>
      guard(() async {
        if (reason.trim().isEmpty) {
          throw Exception('Please provide transfer reasons.');
        }
        if (fromTrainer.uid == toTrainer.uid) {
          throw Exception('Pick a different destination trainer.');
        }

        final request = AppRequest(
          id: '',
          type: RequestType.clientTransfer,
          status: RequestStatus.pendingManager,
          branchId: client.branchId,
          createdById: actor.uid,
          createdByName: actor.name,
          createdByRole: actor.role.key,
          createdAt: DateTime.now(),
          trainerId: fromTrainer.uid,
          trainerName: fromTrainer.name,
          toTrainerId: toTrainer.uid,
          toTrainerName: toTrainer.name,
          clientId: client.id,
          clientName: client.name,
          transferPermanent: permanent,
          transferSessions: client.remainingSessions,
          fromDay: permanent ? null : fromDay,
          toDay: permanent ? null : (toDay ?? fromDay),
          reason: reason.trim(),
          history: [_event(actor, 'Requested member transfer', reason)],
          participantIds: {actor.uid, fromTrainer.uid, toTrainer.uid}.toList(),
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
        await _sb.from(SupabaseTables.clients).update({
          'has_transfer_request': true,
          'pending_transfer_reason': reason.trim(),
        }).eq('id', client.id);
      });

  @override
  Future<Result<void>> createScheduleChangeRequest({
    required AppUser trainer,
    required WorkSchedule requested,
    required String reason,
  }) =>
      guard(() async {
        if (reason.trim().isEmpty) throw Exception('Reason is required.');
        final request = AppRequest(
          id: '',
          type: RequestType.scheduleChange,
          status: RequestStatus.pendingAssistant,
          branchId: trainer.branchId ?? '',
          createdById: trainer.uid,
          createdByName: trainer.name,
          createdByRole: trainer.role.key,
          createdAt: DateTime.now(),
          trainerId: trainer.uid,
          trainerName: trainer.name,
          requestedShift: requested.shiftType.key,
          requestedStartHour: requested.startHour,
          requestedEndHour: requested.endHour,
          requestedDays: requested.days,
          reason: reason.trim(),
          history: [_event(trainer, 'Requested shift change', reason)],
          participantIds: [trainer.uid],
        );
        await _sb.from(SupabaseTables.requests).insert(request.toRow());
      });

  @override
  Future<Result<void>> decide({
    required AppRequest request,
    required AppUser actor,
    required bool approve,
    AppUser? coverTrainer,
    int? packageSessions,
    double? packagePrice,
    int? discountPct,
    WorkSchedule? approvedSchedule,
    UserRole? approvedRole,
    String? note,
  }) =>
      guard(() async {
        if (!RequestPolicy.canAct(request, actor)) {
          throw Exception('You cannot act on this request.');
        }
        if (request.type == RequestType.offDayBooking) {
          await _decideOffDay(request, actor, approve, coverTrainer, note);
          return;
        }
        if (request.type == RequestType.coachJoin) {
          await _decideCoachJoin(
            request,
            actor,
            approve,
            packageSessions: packageSessions ?? request.packageSessions,
            packagePrice: packagePrice ?? request.packagePrice,
            discountPct: discountPct ?? request.discountPct,
            note: note,
          );
          return;
        }
        if (request.type == RequestType.subscriptionRenewal) {
          await _decideRenewal(
            request,
            actor,
            approve,
            discountPct ?? request.discountPct,
            note,
          );
          return;
        }

        final next = RequestPolicy.next(request, actor, approve: approve);
        final action = !approve
            ? 'Rejected'
            : next == RequestStatus.approved
                ? 'Final approval'
                : 'Approved';
        final update = _update(
          request,
          actor,
          next,
          action,
          note,
          rejectReason: approve ? null : note,
        );

        if (request.type == RequestType.leave && next == RequestStatus.approved) {
          await _finalizeLeave(request, update, actor);
        } else if (request.type == RequestType.discountUnlock &&
            next == RequestStatus.approved) {
          await _sb
              .from(SupabaseTables.requests)
              .update(update)
              .eq('id', request.id);
          await _sb
              .from(SupabaseTables.users)
              .update({'discount15_unlocked': true})
              .eq('id', request.createdById);
        } else if (request.type == RequestType.clientTransfer) {
          await _finalizeClientTransfer(request, update, approve);
        } else if (request.type == RequestType.scheduleChange &&
            next == RequestStatus.approved) {
          await _sb
              .from(SupabaseTables.requests)
              .update(update)
              .eq('id', request.id);
          await _sb
              .from(SupabaseTables.users)
              .update({
                'schedule': WorkSchedule(
                  days: request.requestedDays.isEmpty
                      ? const [1, 2, 3, 4, 6, 7]
                      : request.requestedDays,
                  shiftType: ShiftType.fromKey(request.requestedShift),
                  startHour: request.requestedStartHour ?? 6,
                  endHour: request.requestedEndHour ?? 15,
                ).toMap(),
              })
              .eq('id', request.trainerId!);
        } else if (request.type == RequestType.coachOnboarding &&
            next == RequestStatus.approved) {
          final targetId = request.targetUserId ?? request.createdById;
          final schedule = approvedSchedule ??
              WorkSchedule(
                days: request.requestedDays.isEmpty
                    ? const [1, 2, 3, 4, 6, 7]
                    : request.requestedDays,
                shiftType: ShiftType.fromKey(request.requestedShift),
                startHour: request.requestedStartHour ?? 6,
                endHour: request.requestedEndHour ?? 15,
              );
          await _sb
              .from(SupabaseTables.users)
              .update({
                'active': true,
                'branch_id': request.branchId,
                'schedule': schedule.toMap(),
                if (approvedRole != null) 'role': approvedRole.key,
              })
              .eq('id', targetId);
          await _sb
              .from(SupabaseTables.requests)
              .update(update)
              .eq('id', request.id);
        } else {
          await _sb
              .from(SupabaseTables.requests)
              .update(update)
              .eq('id', request.id);
        }
      });

  @override
  Future<Result<void>> convertInstaPayToCash({
    required AppRequest request,
    required AppUser director,
    String? note,
  }) =>
      guard(() async {
        if (!RequestPolicy.canConvertInstaPayToCash(request, director)) {
          throw Exception(
            'Only the Fitness Director can reject InstaPay and convert to Cash.',
          );
        }
        await _sb
            .from(SupabaseTables.requests)
            .update(
              _update(
                request,
                director,
                RequestStatus.pendingTrainer,
                'InstaPay rejected · converted to Cash',
                note ?? 'Converted to Cash payment by Director.',
                extra: {
                  'payment_method': PaymentMethod.cash.key,
                  'converted_to_cash': true,
                },
              ),
            )
            .eq('id', request.id);
      });

  Future<void> _decideCoachJoin(
    AppRequest r,
    AppUser actor,
    bool approve, {
    int? packageSessions,
    double? packagePrice,
    required int discountPct,
    String? note,
  }) async {
    if (!approve) {
      await _sb
          .from(SupabaseTables.requests)
          .update(
            _update(
              r,
              actor,
              RequestStatus.rejected,
              'Rejected',
              note,
              rejectReason: note ??
                  (r.coachAccepted
                      ? 'Payment declined.'
                      : 'Join request declined.'),
            ),
          )
          .eq('id', r.id);
      return;
    }

    if (discountPct == 15 &&
        !actor.discount15Unlocked &&
        !actor.role.isDirector) {
      throw Exception(
        '15% discount is locked. Ask the Director to unlock it first.',
      );
    }

    if (!r.coachAccepted) {
      final sessions = packageSessions ?? 0;
      final basePrice = packagePrice ?? 0;
      if (sessions <= 0 || basePrice <= 0) {
        throw Exception('Select a session package before accepting.');
      }
      final finalAmount = GymAppConfig.discounted(basePrice, discountPct);
      await _sb
          .from(SupabaseTables.requests)
          .update(
            _update(
              r,
              actor,
              RequestStatus.pendingMember,
              'Accepted ($sessions sessions${discountPct > 0 ? ' · -$discountPct%' : ''})',
              note,
              extra: {
                'coach_accepted': true,
                'package_sessions': sessions,
                'package_price': basePrice,
                'discount_pct': discountPct,
                'final_amount': finalAmount,
              },
            ),
          )
          .eq('id', r.id);
      return;
    }

    final sessions = packageSessions ?? r.packageSessions ?? 0;
    final basePrice = packagePrice ?? r.packagePrice ?? 0;
    final finalAmount = GymAppConfig.discounted(basePrice, discountPct);
    final tid = r.trainerId ?? actor.uid;
    final tname = r.trainerName ?? actor.name;
    final paymentKey = r.paymentMethod ?? PaymentMethod.cash.key;
    final trainingType = TrainingType.fromKey(r.sessionType);

    await _sb.rpc(
      'activate_subscription',
      params: {
        'p_client_id': r.clientId!,
        'p_trainer_id': tid,
        'p_trainer_name': tname,
        'p_training_type': trainingType.key,
        'p_package_sessions': sessions,
        'p_package_price': basePrice,
        'p_discount_pct': discountPct,
        'p_paid_amount': finalAmount,
        'p_payment_method': paymentKey,
        'p_detail':
            'Joined ${r.clientName ?? 'Member'} · $sessions sessions'
            '${discountPct > 0 ? ' (-$discountPct%)' : ''}'
            ' · ${paymentKey.toUpperCase()}',
      },
    );

    await _sb
        .from(SupabaseTables.requests)
        .update(
          _update(
            r,
            actor,
            RequestStatus.approved,
            'Confirmed payment${discountPct > 0 ? ' (-$discountPct%)' : ''}',
            note,
            extra: {
              'discount_pct': discountPct,
              'final_amount': finalAmount,
            },
          ),
        )
        .eq('id', r.id);
  }

  Future<void> _decideRenewal(
    AppRequest r,
    AppUser actor,
    bool approve,
    int discountPct,
    String? note,
  ) async {
    if (!approve) {
      await _sb
          .from(SupabaseTables.requests)
          .update(
            _update(
              r,
              actor,
              RequestStatus.rejected,
              'Rejected',
              note,
              rejectReason: note ?? 'Renewal declined.',
            ),
          )
          .eq('id', r.id);
      return;
    }

    if (discountPct == 15 &&
        !actor.discount15Unlocked &&
        !actor.role.isDirector) {
      throw Exception(
        '15% discount is locked. Ask the Director to unlock it first.',
      );
    }

    final basePrice = r.packagePrice ?? 0;
    final finalAmount = GymAppConfig.discounted(basePrice, discountPct);
    final sessions = r.packageSessions ?? 0;
    final tid = r.trainerId ?? actor.uid;
    final tname = r.trainerName ?? actor.name;
    final paymentKey = r.paymentMethod ?? PaymentMethod.cash.key;

    final cRow = await _sb
        .from(SupabaseTables.clients)
        .select()
        .eq('id', r.clientId!)
        .single();
    final client = Client.fromRow(cRow);
    final existingPlan = client.planFor(tid);
    final trainingType =
        existingPlan?.trainingType ?? TrainingType.fromKey(r.sessionType);

    await _sb.rpc(
      'activate_subscription',
      params: {
        'p_client_id': r.clientId!,
        'p_trainer_id': tid,
        'p_trainer_name': tname,
        'p_training_type': trainingType.key,
        'p_package_sessions': sessions,
        'p_package_price': basePrice,
        'p_discount_pct': discountPct,
        'p_paid_amount': finalAmount,
        'p_payment_method': paymentKey,
        'p_detail':
            'Renewal ${r.clientName ?? 'Member'} · $sessions sessions'
            '${discountPct > 0 ? ' (-$discountPct%)' : ''}'
            ' · ${paymentKey.toUpperCase()}',
      },
    );

    await _sb
        .from(SupabaseTables.requests)
        .update(
          _update(
            r,
            actor,
            RequestStatus.approved,
            'Confirmed renewal${discountPct > 0 ? ' (-$discountPct%)' : ''}',
            note,
            extra: {
              'discount_pct': discountPct,
              'final_amount': finalAmount,
            },
          ),
        )
        .eq('id', r.id);
  }

  Future<void> _finalizeClientTransfer(
    AppRequest r,
    Map<String, dynamic> update,
    bool approve,
  ) async {
    await _sb.from(SupabaseTables.requests).update(update).eq('id', r.id);

    final cRow = await _sb
        .from(SupabaseTables.clients)
        .select()
        .eq('id', r.clientId!)
        .maybeSingle();

    final clientUpdate = <String, dynamic>{
      'has_transfer_request': false,
      'pending_transfer_reason': null,
    };

    if (approve && cRow != null && r.toTrainerId != null) {
      final client = Client.fromRow(cRow);
      final fromId = r.trainerId ?? client.trainerId;
      final toId = r.toTrainerId!;
      final toName = r.toTrainerName ?? '';
      final fromPlan = client.planFor(fromId);
      final updatedIds = {
        ...client.allTrainerIds.where((id) => id != fromId),
        toId,
      }.toList();

      clientUpdate['trainer_ids'] = updatedIds;
      if (client.trainerId == fromId || client.trainerId.isEmpty) {
        clientUpdate['trainer_id'] = toId;
        clientUpdate['trainer_name'] = toName;
      }

      final plansJson = Map<String, dynamic>.from(
        (cRow['coach_plans'] as Map?) ?? const {},
      );
      if (fromPlan != null) {
        plansJson[toId] = {
          ...fromPlan.toMap(),
          'trainerId': toId,
          'trainerName': toName,
        };
        if (fromId.isNotEmpty && fromId != toId) {
          plansJson.remove(fromId);
        }
        clientUpdate['coach_plans'] = plansJson;
      }

      final authUid = client.authUid;
      if (authUid != null &&
          (client.trainerId == fromId || client.trainerId.isEmpty)) {
        await _sb
            .from(SupabaseTables.users)
            .update({'trainer_id': toId})
            .eq('id', authUid);
      }
    }

    await _sb
        .from(SupabaseTables.clients)
        .update(clientUpdate)
        .eq('id', r.clientId!);
  }

  Map<String, dynamic> _update(
    AppRequest current,
    AppUser actor,
    RequestStatus next,
    String action,
    String? note, {
    String? rejectReason,
    Map<String, dynamic> extra = const {},
    List<String> extraParticipants = const [],
  }) {
    final history = [
      ...current.history.map((e) => e.toMap()),
      _event(actor, action, note).toMap(),
    ];
    final participants = {
      ...current.participantIds,
      actor.uid,
      ...extraParticipants,
    }.toList();

    return {
      'status': next.key,
      'updated_at': SbX.iso(DateTime.now()),
      'history': history,
      'participant_ids': participants,
      if (rejectReason != null && rejectReason.trim().isNotEmpty)
        'cancel_reason': rejectReason.trim(),
      ...extra,
    };
  }

  String _slotId(String trainerId, String dayKey, int hour) =>
      SupabaseTables.sessionId(trainerId, dayKey, hour);

  String? _conflict(TrainingSession? s, String trainerName, String clientId) {
    if (s == null || !s.isActive) return null;
    if (s.clientIds.contains(clientId)) return null;
    if (s.type == TrainingType.oneToOne) {
      return '$trainerName already has a 1:1 session at that hour.';
    }
    if (s.isFull) {
      return "$trainerName's group at that hour is full "
          '(${TrainingType.groupCapacity}/${TrainingType.groupCapacity}).';
    }
    return null;
  }

  Future<void> _decideOffDay(
    AppRequest r,
    AppUser actor,
    bool approve,
    AppUser? cover,
    String? note,
  ) async {
    final dayKey = r.dayKey!;
    final hour = r.hour!;

    switch (r.status) {
      case RequestStatus.pendingTrainer:
        if (!approve) {
          await _sb
              .from(SupabaseTables.requests)
              .update(
                _update(
                  r,
                  actor,
                  RequestStatus.rejected,
                  'Rejected by trainer',
                  note,
                  rejectReason: note ?? 'Your trainer declined the request.',
                ),
              )
              .eq('id', r.id);
          return;
        }
        if (cover == null) throw Exception('Pick a cover trainer first.');
        final slotRow = await _sb
            .from(SupabaseTables.sessions)
            .select()
            .eq('id', _slotId(cover.uid, dayKey, hour))
            .maybeSingle();
        final slot = slotRow == null ? null : TrainingSession.fromRow(slotRow);
        final conflict = _conflict(slot, cover.name, r.clientId!);
        final coverFields = {
          'cover_trainer_id': cover.uid,
          'cover_trainer_name': cover.name,
        };
        if (conflict != null) {
          await _sb
              .from(SupabaseTables.requests)
              .update(
                _update(
                  r,
                  actor,
                  RequestStatus.cancelled,
                  'Auto-cancelled',
                  conflict,
                  rejectReason: conflict,
                  extra: coverFields,
                  extraParticipants: [cover.uid],
                ),
              )
              .eq('id', r.id);
          return;
        }
        final groupOpen =
            slot != null && slot.isActive && slot.type == TrainingType.group;
        final memberIsOneToOne = r.sessionType != TrainingType.group.key;
        final next = groupOpen && memberIsOneToOne
            ? RequestStatus.pendingMember
            : RequestStatus.pendingCover;
        await _sb
            .from(SupabaseTables.requests)
            .update(
              _update(
                r,
                actor,
                next,
                'Approved · cover: ${cover.name}',
                note,
                extra: {
                  ...coverFields,
                  'joins_group': groupOpen,
                  if (groupOpen) 'session_type': TrainingType.group.key,
                  'cancel_reason': null,
                },
                extraParticipants: [cover.uid],
              ),
            )
            .eq('id', r.id);

      case RequestStatus.pendingMember:
        await _sb
            .from(SupabaseTables.requests)
            .update(
              approve
                  ? _update(
                      r,
                      actor,
                      RequestStatus.pendingCover,
                      'Agreed to join the group',
                      note,
                    )
                  : _update(
                      r,
                      actor,
                      RequestStatus.cancelled,
                      'Declined the group',
                      note,
                      rejectReason: 'You declined joining the group session.',
                    ),
            )
            .eq('id', r.id);

      case RequestStatus.pendingCover:
        if (!approve) {
          await _sb
              .from(SupabaseTables.requests)
              .update(
                _update(
                  r,
                  actor,
                  RequestStatus.pendingTrainer,
                  'Cover declined',
                  note,
                  extra: {
                    'cover_trainer_id': null,
                    'cover_trainer_name': null,
                    'joins_group': false,
                  },
                ),
              )
              .eq('id', r.id);
          return;
        }
        await _hold(r, actor, note);

      case RequestStatus.pendingManager:
        final sessionId =
            r.holdSessionId ?? _slotId(r.coverTrainerId!, dayKey, hour);
        final sRow = await _sb
            .from(SupabaseTables.sessions)
            .select()
            .eq('id', sessionId)
            .maybeSingle();
        final session = sRow == null ? null : TrainingSession.fromRow(sRow);

        if (approve) {
          if (session == null || !session.clientIds.contains(r.clientId)) {
            throw Exception(
              'The held hour no longer exists. Ask the trainer to restart.',
            );
          }
          final remaining =
              session.pendingClientIds.where((c) => c != r.clientId).toList();
          await _sb
              .from(SupabaseTables.sessions)
              .update({
                'pending_client_ids': remaining,
                if (session.isPending && remaining.isEmpty)
                  'status': SessionStatus.booked.key,
              })
              .eq('id', sessionId);
          await _sb
              .from(SupabaseTables.requests)
              .update(
                _update(
                  r,
                  actor,
                  RequestStatus.approved,
                  'Final approval · booked',
                  note,
                ),
              )
              .eq('id', r.id);
        } else {
          await _releaseSession(session, r.clientId!);
          await _sb
              .from(SupabaseTables.requests)
              .update(
                _update(
                  r,
                  actor,
                  RequestStatus.rejected,
                  'Rejected',
                  note,
                  rejectReason: note ?? 'The manager declined the request.',
                ),
              )
              .eq('id', r.id);
        }

      default:
        throw Exception('This request is already closed.');
    }
  }

  Future<void> _hold(AppRequest r, AppUser actor, String? note) async {
    final coverId = r.coverTrainerId!;
    final sid = _slotId(coverId, r.dayKey!, r.hour!);
    final existingRow = await _sb
        .from(SupabaseTables.sessions)
        .select()
        .eq('id', sid)
        .maybeSingle();
    final existing =
        existingRow == null ? null : TrainingSession.fromRow(existingRow);

    final conflict = _conflict(
      existing,
      r.coverTrainerName ?? 'The cover trainer',
      r.clientId!,
    );
    if (conflict != null) {
      await _sb
          .from(SupabaseTables.requests)
          .update(
            _update(
              r,
              actor,
              RequestStatus.cancelled,
              'Auto-cancelled',
              conflict,
              rejectReason: conflict,
            ),
          )
          .eq('id', r.id);
      return;
    }

    final groupOpen =
        existing != null && existing.isActive && existing.type == TrainingType.group;
    if (groupOpen && !r.joinsGroup && r.sessionType != TrainingType.group.key) {
      await _sb
          .from(SupabaseTables.requests)
          .update(
            _update(
              r,
              actor,
              RequestStatus.pendingMember,
              'A group opened at that hour',
              note,
              extra: {
                'joins_group': true,
                'session_type': TrainingType.group.key,
              },
            ),
          )
          .eq('id', r.id);
      return;
    }

    if (existing == null || !existing.isActive) {
      final session = TrainingSession(
        id: sid,
        trainerId: coverId,
        trainerName: r.coverTrainerName,
        branchId: r.branchId,
        dayKey: r.dayKey!,
        hour: r.hour!,
        type: TrainingType.fromKey(r.sessionType),
        clientIds: [r.clientId!],
        clientNames: {r.clientId!: r.clientName ?? 'Member'},
        status: SessionStatus.pending,
        pendingClientIds: [r.clientId!],
        originalTrainerId: r.trainerId,
        requestId: r.id,
      );
      final payload = {
        ...session.toRow(),
        'created_at': SbX.iso(DateTime.now()),
      };
      if (existingRow != null) {
        await _sb.from(SupabaseTables.sessions).update(payload).eq('id', sid);
      } else {
        await _sb.from(SupabaseTables.sessions).insert(payload);
      }
    } else {
      final newClientIds = {...existing.clientIds, r.clientId!}.toList();
      final newPending = {...existing.pendingClientIds, r.clientId!}.toList();
      final newNames = {
        ...existing.clientNames,
        r.clientId!: r.clientName ?? 'Member',
      };
      await _sb
          .from(SupabaseTables.sessions)
          .update({
            'client_ids': newClientIds,
            'client_names': newNames,
            'pending_client_ids': newPending,
          })
          .eq('id', sid);
    }

    await _sb
        .from(SupabaseTables.requests)
        .update(
          _update(
            r,
            actor,
            RequestStatus.pendingManager,
            'Cover accepted · hour held',
            note,
            extra: {'hold_session_id': sid},
          ),
        )
        .eq('id', r.id);
  }

  Future<void> _releaseSession(
    TrainingSession? session,
    String clientId, {
    bool canChangeStatus = true,
  }) async {
    if (session == null || !session.clientIds.contains(clientId)) return;
    final remaining = session.clientIds.where((c) => c != clientId).toList();
    if (remaining.isEmpty) {
      await _sb.from(SupabaseTables.sessions).delete().eq('id', session.id);
      return;
    }
    final pendingLeft =
        session.pendingClientIds.where((c) => c != clientId).toList();
    final updatedNames = Map<String, String>.from(session.clientNames)
      ..remove(clientId);
    await _sb
        .from(SupabaseTables.sessions)
        .update({
          'client_ids': remaining,
          'pending_client_ids': pendingLeft,
          'client_names': updatedNames,
          if (canChangeStatus && session.isPending && pendingLeft.isEmpty)
            'status': SessionStatus.booked.key,
        })
        .eq('id', session.id);
  }

  Future<void> _finalizeLeave(
    AppRequest r,
    Map<String, dynamic> update,
    AppUser actor,
  ) async {
    final from = DateX.parseDay(r.fromDay!);
    final to = DateX.parseDay(r.toDay ?? r.fromDay!);
    final days = <String>[
      for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1)))
        DateX.dayKey(d),
    ];

    await _sb.from(SupabaseTables.requests).update(update).eq('id', r.id);

    final userRow = await _sb
        .from(SupabaseTables.users)
        .select('off_dates')
        .eq('id', r.createdById)
        .maybeSingle();
    final currentOff = SbX.strList(userRow ?? const {}, 'offDates', 'off_dates');
    final mergedOff = {...currentOff, ...days}.toList();
    await _sb
        .from(SupabaseTables.users)
        .update({'off_dates': mergedOff})
        .eq('id', r.createdById);

    if (r.breakApproverId != null) {
      final delegation = BreakDelegation(
        id: '',
        branchId: r.branchId,
        delegateId: r.breakApproverId!,
        delegateName: r.breakApproverName ?? 'Trainer',
        fromDay: r.fromDay!,
        toDay: r.toDay ?? r.fromDay!,
        createdById: r.createdById,
        createdByName: r.createdByName,
        reason: 'Covering during leave of ${r.createdByName}',
        leaveRequestId: r.id,
      );
      await _sb.from(SupabaseTables.delegations).insert({
        ...delegation.toRow(),
        'created_at': SbX.iso(DateTime.now()),
      });
    }
  }

  @override
  Future<Result<void>> cancel(AppRequest request, AppUser actor) =>
      guard(() async {
        if (!RequestPolicy.canCancel(request, actor)) {
          throw Exception('Only pending requests you created can be cancelled.');
        }
        final update = _update(
          request,
          actor,
          RequestStatus.cancelled,
          'Cancelled',
          null,
          rejectReason: 'Cancelled by ${actor.name}.',
        );
        if (request.type == RequestType.clientTransfer &&
            request.clientId != null) {
          await _sb
              .from(SupabaseTables.requests)
              .update(update)
              .eq('id', request.id);
          await _sb
              .from(SupabaseTables.clients)
              .update({
                'has_transfer_request': false,
                'pending_transfer_reason': null,
              })
              .eq('id', request.clientId!);
          return;
        }
        final holdId = request.holdSessionId;
        if (holdId != null && request.clientId != null) {
          final sRow = await _sb
              .from(SupabaseTables.sessions)
              .select()
              .eq('id', holdId)
              .maybeSingle();
          await _releaseSession(
            sRow == null ? null : TrainingSession.fromRow(sRow),
            request.clientId!,
            canChangeStatus: actor.role.isCrew,
          );
        }
        await _sb
            .from(SupabaseTables.requests)
            .update(update)
            .eq('id', request.id);
      });
}
