import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/models/app_user.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/logic/auth_cubit.dart';
import '../../features/booking/data/repositories/booking_repository.dart';
import '../../features/booking/data/repositories/booking_repository_impl.dart';
import '../../features/booking/logic/member_booking_cubit.dart';
import '../../features/booking/logic/trainer_schedule_cubit.dart';
import '../../features/breaks/data/repositories/breaks_repository.dart';
import '../../features/breaks/data/repositories/breaks_repository_impl.dart';
import '../../features/breaks/logic/breaks_cubit.dart';
import '../../features/clients/data/repositories/clients_repository.dart';
import '../../features/clients/data/repositories/clients_repository_impl.dart';
import '../../features/clients/logic/client_detail_cubit.dart';
import '../../features/clients/logic/client_form_cubit.dart';
import '../../features/clients/logic/clients_cubit.dart';
import '../../features/home/logic/member_home_cubit.dart';
import '../../features/insights/data/repositories/insights_repository.dart';
import '../../features/insights/data/repositories/insights_repository_impl.dart';
import '../../features/insights/logic/insights_cubit.dart';
import '../../features/requests/data/repositories/requests_repository.dart';
import '../../features/requests/data/repositories/requests_repository_impl.dart';
import '../../features/requests/logic/requests_cubit.dart';
import '../../features/targets/data/repositories/targets_repository.dart';
import '../../features/targets/data/repositories/targets_repository_impl.dart';
import '../../features/team/data/repositories/team_repository.dart';
import '../../features/team/data/repositories/team_repository_impl.dart';
import '../../features/team/logic/team_cubit.dart';
import '../firebase/secondary_auth.dart';
import '../session/session_store.dart';

/// Global service locator wiring for Starly Fit.
final GetIt getIt = GetIt.instance;

abstract final class Injection {
  static void setup(SharedPreferences prefs) {
    // Core
    getIt.registerSingleton<SharedPreferences>(prefs);
    getIt.registerSingleton<SessionStore>(SessionStore());
    getIt.registerLazySingleton<SecondaryAuth>(() => SecondaryAuth());

    // Repositories
    getIt.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl());
    getIt.registerLazySingleton<TargetsRepository>(() => TargetsRepositoryImpl());
    getIt.registerLazySingleton<ClientsRepository>(
      () => ClientsRepositoryImpl(
        secondaryAuth: getIt<SecondaryAuth>(),
        targets: getIt<TargetsRepository>(),
      ),
    );
    getIt.registerLazySingleton<BookingRepository>(() => BookingRepositoryImpl());
    getIt.registerLazySingleton<RequestsRepository>(
      () => RequestsRepositoryImpl(targets: getIt<TargetsRepository>()),
    );
    getIt.registerLazySingleton<BreaksRepository>(() => BreaksRepositoryImpl());
    getIt.registerLazySingleton<TeamRepository>(
      () => TeamRepositoryImpl(secondaryAuth: getIt<SecondaryAuth>()),
    );
    getIt.registerLazySingleton<InsightsRepository>(
      () => InsightsRepositoryImpl(
        team: getIt<TeamRepository>(),
        clients: getIt<ClientsRepository>(),
        booking: getIt<BookingRepository>(),
        breaks: getIt<BreaksRepository>(),
      ),
    );

    // Cubits (fresh instance per screen where state is screen-scoped)
    getIt.registerLazySingleton<AuthCubit>(
      () => AuthCubit(getIt<AuthRepository>(), getIt<SessionStore>()),
    );
    getIt.registerFactoryParam<ClientsCubit, AppUser, void>(
      (viewer, _) => ClientsCubit(getIt<ClientsRepository>(), viewer: viewer),
    );
    getIt.registerFactoryParam<ClientDetailCubit, String, void>(
      (id, _) => ClientDetailCubit(getIt<ClientsRepository>(), clientId: id),
    );
    getIt.registerFactory<ClientFormCubit>(() => ClientFormCubit(getIt<ClientsRepository>()));
    getIt.registerFactoryParam<MemberBookingCubit, AppUser, void>(
      (member, _) => MemberBookingCubit(
        booking: getIt<BookingRepository>(),
        requests: getIt<RequestsRepository>(),
        team: getIt<TeamRepository>(),
        clients: getIt<ClientsRepository>(),
        member: member,
      ),
    );
    getIt.registerFactoryParam<MemberHomeCubit, AppUser, void>(
      (member, _) => MemberHomeCubit(
        clients: getIt<ClientsRepository>(),
        booking: getIt<BookingRepository>(),
        team: getIt<TeamRepository>(),
        member: member,
      ),
    );
    getIt.registerFactoryParam<TrainerScheduleCubit, String, void>(
      (trainerId, _) => TrainerScheduleCubit(getIt<BookingRepository>(), trainerId: trainerId),
    );
    getIt.registerFactoryParam<RequestsCubit, AppUser, void>(
      (viewer, _) => RequestsCubit(getIt<RequestsRepository>(), viewer: viewer),
    );
    getIt.registerFactoryParam<BreaksCubit, AppUser, void>(
      (viewer, _) =>
          BreaksCubit(getIt<BreaksRepository>(), getIt<TeamRepository>(), viewer: viewer),
    );
    getIt.registerFactoryParam<TeamCubit, AppUser, void>(
      (viewer, _) => TeamCubit(getIt<TeamRepository>(), viewer: viewer),
    );
    getIt.registerFactoryParam<InsightsCubit, AppUser, void>(
      (viewer, _) => InsightsCubit(getIt<InsightsRepository>(), viewer: viewer),
    );
  }
}
