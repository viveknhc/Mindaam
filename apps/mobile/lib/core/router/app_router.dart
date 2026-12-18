import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';
import 'package:mindaam/features/auth/presentation/login_screen.dart';
import 'package:mindaam/features/auth/presentation/otp_screen.dart';
import 'package:mindaam/features/auth/presentation/splash_screen.dart';
import 'package:mindaam/features/calls/presentation/call_screen.dart';
import 'package:mindaam/features/home/presentation/home_screen.dart';
import 'package:mindaam/features/hosts/presentation/host_profile_screen.dart';
import 'package:mindaam/features/onboarding/presentation/consent_screen.dart';
import 'package:mindaam/features/onboarding/presentation/gender_screen.dart';
import 'package:mindaam/features/onboarding/presentation/profile_setup_screen.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mindaam/features/settings/presentation/settings_screen.dart';
import 'package:mindaam/features/verification/presentation/verification_screen.dart';
import 'package:mindaam/features/wallet/presentation/coin_store_screen.dart';

abstract final class Routes {
  static const splash = '/';
  static const login = '/login';
  static const otp = '/login/otp';
  static const gender = '/onboarding/gender';
  static const consent = '/onboarding/consent';
  static const profile = '/onboarding/profile';
  static const home = '/home';
  static const settings = '/settings';
  static const host = '/hosts/:id';
  static const call = '/call';
  static const coins = '/coins';
  static const verification = '/verification';

  static String hostFor(String id) => '/hosts/${Uri.encodeComponent(id)}';

  static String otpFor(LoginMethod method, String destination) => Uri(
    path: otp,
    queryParameters: {'method': method.name, 'to': destination},
  ).toString();
}

const Set<String> _signedOutRoutes = {Routes.login, Routes.otp};

/// Where the user should be, given the session and where they are now.
/// Returns null to stay put. Kept pure so it is easy to unit test.
@visibleForTesting
String? redirectFor(AsyncValue<Me?> session, String location) {
  if (!session.hasValue) {
    // Starting up, or failed to load: the splash shows progress or a retry.
    return location == Routes.splash ? null : Routes.splash;
  }
  final me = session.value;
  if (me == null) {
    return _signedOutRoutes.contains(location) ? null : Routes.login;
  }
  final step = switch (me.nextOnboardingStep) {
    OnboardingStep.gender => Routes.gender,
    OnboardingStep.consent => Routes.consent,
    OnboardingStep.profile => Routes.profile,
    null => null,
  };
  if (step != null) return location == step ? null : step;
  if (location == Routes.splash ||
      _signedOutRoutes.contains(location) ||
      location.startsWith('/onboarding')) {
    return Routes.home;
  }
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(sessionControllerProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(sessionControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (_, _) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'otp',
            builder: (_, state) {
              final q = state.uri.queryParameters;
              return OtpScreen(
                method: LoginMethod.values.byName(q['method'] ?? 'phone'),
                destination: q['to'] ?? '',
              );
            },
          ),
        ],
      ),
      GoRoute(path: Routes.gender, builder: (_, _) => const GenderScreen()),
      GoRoute(path: Routes.consent, builder: (_, _) => const ConsentScreen()),
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => const ProfileSetupScreen(),
      ),
      GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
      GoRoute(path: Routes.call, builder: (_, _) => const CallScreen()),
      GoRoute(
        path: Routes.verification,
        builder: (_, _) => const VerificationScreen(),
      ),
      GoRoute(
        path: Routes.coins,
        builder: (_, _) => const CoinStoreScreen(),
      ),
      GoRoute(
        path: Routes.host,
        builder: (_, state) =>
            HostProfileScreen(hostId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
