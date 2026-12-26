import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import '../l10n/localized_text.dart';

import 'package:go_router/go_router.dart';

import '../features/agency/presentation/agency_pages.dart';
import '../features/agency/public_agency_profile_page.dart';
import '../features/reports/report_agency_page.dart';
import '../features/reminders/reminder_settings_page.dart';
import '../features/reminders/reminder_preview_page.dart';
import '../features/reservations/reservation_passes_page.dart';
import '../features/agency/presentation/agency_published_trip_page.dart';
import '../features/agency/checkin/checkin_page.dart';
import '../features/agency/billing/billing_page.dart';
import '../features/agency/pricing/pricing_page.dart';
import '../features/agency/pricing/pricing_models.dart';
import '../features/explore/explore_page.dart';
import '../features/auth/account_type_page.dart';
import '../features/auth/auth_method_page.dart';
import '../features/auth/login_page.dart';
import '../features/auth/password_recovery_navigation.dart';
import '../features/auth/password_recovery_pages.dart';
import '../features/auth/google_auth_service.dart';
import '../features/auth/register_agency_page.dart';
import '../features/auth/register_traveler_page.dart';
import '../features/auth/verify_email_page.dart';
import '../data/models/email_registration_models.dart';
import '../features/filters/filter_page.dart';
import '../features/announcements/trip_announcements_page.dart';
import '../features/memories/trip_memories_page.dart';
import '../features/reservations/reservation_details_page.dart';
import '../features/shell/traveler_shell.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/traveler_trip_history_page.dart';
import '../features/trip_details/trip_details_page.dart';
import '../features/trip_details/shared_trip_page.dart';
import '../features/trip_details/guest_trip_details_page.dart';
import '../features/welcome/welcome_page.dart';
import 'session_gate.dart';
import '../core/theme/safra_colors.dart';
import '../core/widgets/double_back_to_exit.dart';

CustomTransitionPage<void> _pageTransition({
  required Widget child,
  required LocalKey key,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.025, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

bool _isAgencyRoute(String path) =>
    path == '/agency' || path.startsWith('/agency/');

bool _isTravelerRoute(String path) =>
    path == '/traveler' || path.startsWith('/traveler/');

String? _safeReturnPath(String? value) {
  if (value == null || value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (_isAgencyRoute(uri.path) || _isTravelerRoute(uri.path)) {
    return uri.toString();
  }
  return null;
}

String _roleDestination(Uri uri, String home) {
  final target = _safeReturnPath(uri.queryParameters['from']);
  if (target == null) return home;
  final path = Uri.parse(target).path;
  return path == home || path.startsWith('$home/') ? target : home;
}

String _loginRedirect(GoRouterState state) {
  final from = state.uri.toString();
  return Uri(
    path: '/auth-method',
    queryParameters: {'mode': 'signin', 'from': from},
  ).toString();
}

GoRouter buildAppRouter(
  SessionGate gate, {
  String initialLocation = '/',
  ValueNotifier<bool>? resumeRegistration,
  VoidCallback? onLeaveVerification,
  void Function(RegistrationRole)? onLeaveRegistrationForm,
  GlobalKey<NavigatorState>? navigatorKey,
  List<NavigatorObserver> observers = const [],
}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    observers: observers,
    initialLocation: initialLocation,
    refreshListenable: Listenable.merge([gate, resumeRegistration]),
    redirect: (context, state) {
      final path = state.uri.path;
      if (path == resetPasswordPath) {
        return state.extra is PasswordResetEntry ? null : forgotPasswordPath;
      }
      if (path == forgotPasswordPath) return null;
      final agencyRoute = _isAgencyRoute(path);
      final travelerRoute = _isTravelerRoute(path);
      final publicAuthRoute =
          path == '/auth-method' ||
          path == '/login' ||
          path == '/register' ||
          path.startsWith('/register/');

      if (gate.state == SessionState.agencyCheckin) {
        final checkinRoute = RegExp(r'^/agency/trips/[^/]+/check-in$');
        return path == '/agency/offline-check-in' || checkinRoute.hasMatch(path)
            ? null
            : '/agency/offline-check-in';
      }

      if (gate.state == SessionState.checking ||
          gate.state == SessionState.unavailable) {
        return path == '/session'
            ? null
            : Uri(
                path: '/session',
                queryParameters: {'from': state.uri.toString()},
              ).toString();
      }

      if (path == '/session') {
        final from = state.uri.queryParameters['from'];
        final origin = Uri.tryParse(from ?? '');
        final login =
            origin != null &&
            !origin.hasScheme &&
            !origin.hasAuthority &&
            (origin.path == '/login' ||
                origin.path == '/auth-method' ||
                origin.path == '/register' ||
                origin.path.startsWith('/register/'));
        if (gate.state == SessionState.agency ||
            gate.state == SessionState.traveler) {
          final home = gate.state == SessionState.agency
              ? '/agency'
              : '/traveler';
          return login
              ? _roleDestination(origin, home)
              : _safeReturnPath(from) ?? home;
        }
        if (login) return origin.toString();
        if (resumeRegistration?.value == true ||
            origin?.path == '/register/verify') {
          return '/register/verify';
        }
        return '/';
      }

      if (gate.state == SessionState.agency) {
        if (path == '/agency/offline-check-in') return '/agency/trips';
        if (travelerRoute) return '/';
        if (path == '/' || publicAuthRoute) {
          return _roleDestination(state.uri, '/agency');
        }
        return null;
      }

      if (gate.state == SessionState.traveler) {
        if (agencyRoute) return '/?blocked=agency';
        if (path == '/' || publicAuthRoute) {
          if (state.uri.queryParameters['blocked'] == 'agency') return null;
          return _roleDestination(state.uri, '/traveler');
        }
        return null;
      }

      if (agencyRoute) return '/';
      if (travelerRoute) return _loginRedirect(state);
      if (path == '/' && resumeRegistration?.value == true) {
        return '/register/verify';
      }
      return null;
    },
    routes: [
      if (kDebugMode)
        GoRoute(
          path: '/reminder-preview',
          builder: (context, state) => const ReminderPreviewPage(),
        ),
      GoRoute(
        path: '/traveler/reminders',
        builder: (context, state) => const ReminderSettingsPage(),
      ),
      GoRoute(
        path: '/agency/reminders',
        builder: (context, state) => const ReminderSettingsPage(),
      ),
      GoRoute(
        path: '/traveler/reservations/:reservationId/ticket',
        builder: (context, state) => ReservationPassesPage(
          reservationId: state.pathParameters['reservationId']!,
        ),
      ),
      GoRoute(
        path: '/agency/offline-check-in',
        builder: (context, state) => const DoubleBackToExit(
          key: ValueKey('/agency/offline-check-in'),
          child: OfflineCheckinTripsPage(),
        ),
      ),
      GoRoute(
        path: '/session',
        builder: (context, state) => ListenableBuilder(
          listenable: gate,
          builder: (context, _) => Scaffold(
            body: Center(
              child: gate.state == SessionState.unavailable
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const LocalizedText(
                          'Connect to the internet to verify your session or sign in.',
                        ),
                        TextButton(
                          onPressed: gate.check,
                          child: const LocalizedText('Retry'),
                        ),
                      ],
                    )
                  : const ColoredBox(color: SafraColors.background),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const DoubleBackToExit(key: ValueKey('/'), child: WelcomePage()),
      ),
      GoRoute(
        path: '/agencies/:agencyId',
        builder: (context, state) => PublicAgencyProfilePage(
          agencyId: state.pathParameters['agencyId']!,
          sourceTripId: state.uri.queryParameters['from_trip'],
        ),
      ),
      GoRoute(
        path: '/guest',
        builder: (context, state) => DoubleBackToExit(
          key: const ValueKey('/guest'),
          child: ExplorePage(
            guestMode: true,
            initialFilters: state.uri.queryParameters,
          ),
        ),
      ),
      GoRoute(
        path: '/guest/filters',
        builder: (context, state) => const FilterPage(guestMode: true),
      ),
      GoRoute(
        path: '/guest/trips/:tripId',
        builder: (context, state) =>
            GuestTripDetailsPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/auth-method',
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: AuthMethodPage(
            isRegistration: state.uri.queryParameters['mode'] == 'register',
            registrationRole: state.uri.queryParameters['role'],
            returnPath: _safeReturnPath(state.uri.queryParameters['from']),
          ),
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: LoginPage(
            google: state.extra as GoogleSelection?,
            registrationComplete:
                state.uri.queryParameters['registrationComplete'] == '1',
            passwordResetComplete:
                state.uri.queryParameters['passwordResetComplete'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: forgotPasswordPath,
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: ForgotPasswordPage(
            prefill: state.extra as PasswordRecoveryPrefill?,
          ),
        ),
      ),
      GoRoute(
        path: resetPasswordPath,
        pageBuilder: (context, state) {
          final entry = state.extra as PasswordResetEntry;
          return _pageTransition(
            key: state.pageKey,
            child: ResetPasswordPage(key: ObjectKey(entry), entry: entry),
          );
        },
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: AccountTypePage(
            google: state.extra as GoogleSelection?,
            returnPath: _safeReturnPath(state.uri.queryParameters['from']),
          ),
        ),
      ),
      GoRoute(
        path: '/register/traveler',
        onExit: (_, _) {
          onLeaveRegistrationForm?.call(RegistrationRole.traveler);
          return true;
        },
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: RegisterTravelerPage(google: state.extra as GoogleSelection?),
        ),
      ),
      GoRoute(
        path: '/register/agency',
        onExit: (_, _) {
          onLeaveRegistrationForm?.call(RegistrationRole.agency);
          return true;
        },
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: RegisterAgencyPage(google: state.extra as GoogleSelection?),
        ),
      ),
      GoRoute(
        path: '/register/verify',
        onExit: (_, _) {
          onLeaveVerification?.call();
          return true;
        },
        pageBuilder: (context, state) =>
            _pageTransition(key: state.pageKey, child: const VerifyEmailPage()),
      ),
      GoRoute(
        path: '/traveler',
        pageBuilder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return _pageTransition(
            key: state.pageKey,
            child: TravelerShell(
              initialIndex: tab.clamp(0, 3),
              exploreFilters: state.uri.queryParameters,
            ),
          );
        },
        routes: [
          GoRoute(
            path: 'reservations/:reservationId',
            builder: (context, state) => ReservationDetailsPage(
              reservationId: state.pathParameters['reservationId']!,
            ),
          ),
          GoRoute(
            path: 'trips/:tripId/announcements/:announcementId',
            builder: (context, state) => TripAnnouncementsPage(
              tripId: state.pathParameters['tripId'],
              announcementId: state.pathParameters['announcementId'],
            ),
          ),
          GoRoute(
            path: 'trips/:tripId/memories',
            builder: (context, state) => TravelerTripMemoriesPage(
              tripId: state.pathParameters['tripId']!,
            ),
          ),
          GoRoute(
            path: 'trip-details',
            pageBuilder: (context, state) => _pageTransition(
              key: state.pageKey,
              child: TripDetailsPage(
                tripId: state.uri.queryParameters['trip_id'] ?? '',
              ),
            ),
          ),
          GoRoute(
            path: 'filters',
            pageBuilder: (context, state) =>
                _pageTransition(key: state.pageKey, child: const FilterPage()),
          ),
          GoRoute(
            path: 'search-results',
            redirect: (context, state) {
              final params = Map<String, String>.from(state.uri.queryParameters)
                ..remove('page');
              return Uri(path: '/traveler', queryParameters: params).toString();
            },
          ),
        ],
      ),
      GoRoute(
        path: '/traveler/profile/edit',
        builder: (context, state) => const TravelerEditProfilePage(),
      ),
      GoRoute(
        path: '/traveler/profile/history',
        builder: (context, state) => const TravelerTripHistoryPage(),
      ),
      GoRoute(
        path: '/traveler/agencies/:agencyId/report',
        builder: (context, state) =>
            ReportAgencyPage(agencyId: state.pathParameters['agencyId']!),
      ),
      GoRoute(
        path: '/agency',
        builder: (context, state) => const DoubleBackToExit(
          key: ValueKey('/agency'),
          child: AgencyDashboardPage(),
        ),
      ),
      GoRoute(
        path: '/agency/trips',
        builder: (context, state) => const DoubleBackToExit(
          key: ValueKey('/agency/trips'),
          child: AgencyTripsPage(),
        ),
      ),
      GoRoute(
        path: '/agency/shared-trips/:tripId',
        builder: (context, state) =>
            SharedTripPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/pricing',
        builder: (context, state) => const AgencyPricingPage(),
      ),
      GoRoute(
        path: '/agency/trips/new',
        builder: (context, state) => AgencyTripEditorPage(
          pricingSeed: state.extra is PricingDraftSeed
              ? state.extra as PricingDraftSeed
              : null,
        ),
      ),
      GoRoute(
        path: '/agency/trips/:tripId',
        builder: (context, state) => AgencyTripManagementPage(
          key: ValueKey(state.pathParameters['tripId']),
          tripId: state.pathParameters['tripId']!,
        ),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/edit',
        builder: (context, state) =>
            AgencyTripEditorPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/published-details',
        builder: (context, state) =>
            AgencyPublishedTripPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/check-in',
        builder: (context, state) =>
            AgencyCheckinPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/preview',
        builder: (context, state) => AgencyExpeditionPreviewPage(
          tripId: state.pathParameters['tripId']!,
        ),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/requests',
        builder: (context, state) =>
            AgencyReservationsPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/reservations/:reservationId',
        builder: (context, state) => AgencyReservationDetailPage(
          reservationId: state.pathParameters['reservationId']!,
        ),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/participants',
        builder: (context, state) =>
            AgencyParticipantsPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/waiting-list',
        builder: (context, state) =>
            AgencyWaitingListPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/form',
        builder: (context, state) =>
            AgencyFormBuilderPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/form/preview',
        redirect: (context, state) => state.extra is AgencyFormPreviewData
            ? null
            : '/agency/trips/${state.pathParameters['tripId']}/form',
        builder: (context, state) => AgencyFormPreviewPage(
          tripId: state.pathParameters['tripId']!,
          data: state.extra! as AgencyFormPreviewData,
        ),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/announcements',
        builder: (context, state) =>
            AgencyAnnouncementPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/memories',
        builder: (context, state) =>
            AgencyTripMemoriesPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/media',
        builder: (context, state) => AgencyMediaPage(
          tripId: state.pathParameters['tripId']!,
          returnToPreparation:
              state.uri.queryParameters['from'] == 'preparation',
        ),
      ),
      GoRoute(
        path: '/agency/alerts',
        builder: (context, state) => const DoubleBackToExit(
          key: ValueKey('/agency/alerts'),
          child: AgencyAlertsPage(),
        ),
      ),
      GoRoute(
        path: '/agency/profile',
        builder: (context, state) => const DoubleBackToExit(
          key: ValueKey('/agency/profile'),
          child: AgencyProfilePage(),
        ),
      ),
      GoRoute(
        path: '/agency/billing',
        builder: (context, state) => const AgencyBillingPage(),
      ),
      GoRoute(
        path: '/agency/profile/edit',
        builder: (context, state) => const AgencyEditProfilePage(),
      ),
    ],
  );
}
