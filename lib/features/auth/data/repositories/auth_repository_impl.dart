import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_config.dart';
import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/utils/auth_identifier.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/result.dart';
import '../../../clients/data/models/client.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';
import 'auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({SupabaseClient? client})
      : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  @override
  Future<Result<AppUser>> signInCrew({
    required String email,
    required String password,
  }) =>
      guard(() async {
        final resolved = AuthIdentifier.resolveCrewEmail(email);
        final res = await _sb.auth.signInWithPassword(
          email: resolved,
          password: password,
        );
        final uid = res.user?.id;
        if (uid == null) throw Exception('Sign-in returned no user.');
        final profile = await _loadAndCheckUser(uid);
        if (profile.role == UserRole.client) {
          await _sb.auth.signOut();
          throw Exception('Members must sign in on the Member tab using phone & password.');
        }
        return profile;
      });

  @override
  Future<Result<AppUser>> signInMember({
    required String phone,
    required String password,
  }) =>
      guard(() async {
        final email = AuthIdentifier.resolveMemberEmail(phone);
        final res = await _sb.auth.signInWithPassword(
          email: email,
          password: password,
        );
        final uid = res.user?.id;
        if (uid == null) throw Exception('Sign-in returned no user.');
        return _loadAndCheckUser(uid);
      });

  @override
  Future<Result<AppUser>> registerMemberViaQr({
    required String trainerId,
    required String branchId,
    required String name,
    required String phone,
    required String password,
    required Gender gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? goal,
    TrainingType trainingType = TrainingType.oneToOne,
  }) =>
      guard(() async {
        final normPhone = PhoneX.normalize(phone);
        if (normPhone.length < 7) {
          throw Exception('Enter a valid phone number.');
        }
        if (password.trim().length < 6) {
          throw Exception('Password must be at least 6 characters.');
        }

        final fnRes = await _sb.functions.invoke(
          SupabaseConfig.manageAccountsFunction,
          body: {
            'action': 'register_member_qr',
            'trainerId': trainerId,
            'branchId': branchId,
            'name': name.trim(),
            'phone': normPhone,
            'password': password.trim(),
            'gender': gender.key,
            'age': ?age,
            'heightCm': ?heightCm,
            'weightKg': ?weightKg,
            if (goal != null && goal.trim().isNotEmpty) 'goal': goal.trim(),
            'trainingType': trainingType.key,
          },
        );

        final data = fnRes.data is Map
            ? Map<String, dynamic>.from(fnRes.data as Map)
            : <String, dynamic>{};
        if (fnRes.status >= 400 || data['error'] != null) {
          throw Exception(data['error'] ?? 'Could not complete registration.');
        }

        final email = (data['email'] as String?) ?? PhoneX.memberEmail(normPhone);
        final signInRes = await _sb.auth.signInWithPassword(
          email: email,
          password: password.trim(),
        );
        final uid = signInRes.user?.id ?? (data['uid'] as String?);
        if (uid == null) {
          throw Exception('Account created, but sign-in failed.');
        }
        return _loadAndCheckUser(uid);
      });

  @override
  Future<Result<void>> registerCoachViaQr({
    required String branchId,
    required String inviterId,
    required String name,
    required String identifier,
    required String password,
    required Gender gender,
    String? phone,
    required WorkSchedule schedule,
  }) =>
      guard(() async {
        final email = AuthIdentifier.resolveCrewEmail(identifier);
        if (password.trim().length < 6) {
          throw Exception('Password must be at least 6 characters.');
        }

        final fnRes = await _sb.functions.invoke(
          SupabaseConfig.manageAccountsFunction,
          body: {
            'action': 'register_coach_qr',
            'branchId': branchId,
            'inviterId': inviterId,
            'name': name.trim(),
            'email': email,
            'password': password.trim(),
            if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
            'gender': gender.key,
            'shiftType': schedule.shiftType.key,
            'startHour': schedule.startHour,
            'endHour': schedule.endHour,
            'days': schedule.days,
          },
        );

        final data = fnRes.data is Map
            ? Map<String, dynamic>.from(fnRes.data as Map)
            : <String, dynamic>{};
        if (fnRes.status >= 400 || data['error'] != null) {
          throw Exception(data['error'] ?? 'Could not submit coach application.');
        }
      });

  @override
  Future<AppUser?> restoreSession() async {
    final user = _sb.auth.currentUser;
    if (user == null) return null;
    try {
      return await _loadAndCheckUser(user.id);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<AppUser?> watchProfile(String uid) => _sb
      .from(SupabaseTables.users)
      .stream(primaryKey: ['id'])
      .eq('id', uid)
      .map((rows) => rows.isEmpty ? null : AppUser.fromRow(rows.first));

  Future<AppUser> _loadAndCheckUser(String uid) async {
    final row = await _sb
        .from(SupabaseTables.users)
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (row == null) {
      await _sb.auth.signOut();
      throw Exception('Account profile not found. Ask your manager.');
    }
    final user = AppUser.fromRow(row);
    if (!user.active) {
      await _sb.auth.signOut();
      throw Exception('Account disabled. Contact your manager.');
    }
    return user;
  }

  @override
  Future<void> signOut() => _sb.auth.signOut();

  @override
  Future<Result<void>> sendPasswordReset(String email) => guard(() async {
        await _sb.auth.resetPasswordForEmail(
          AuthIdentifier.resolveCrewEmail(email),
        );
      });
}
