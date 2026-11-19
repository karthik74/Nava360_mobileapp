import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/api_client.dart';
import 'core/branding.dart';
import 'core/nava360_splash_screen.dart';
import 'core/pro_ui.dart';
import 'core/theme.dart';
import 'features/tasks/task_reviews_screen.dart';
import 'features/app_update/in_app_update_gate.dart';
import 'features/attendance/attendance_screen.dart';
import 'features/attendance/location_lifecycle.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/biometric/biometric_enroll_gate.dart';
import 'features/auth/biometric/registered_devices_screen.dart';
import 'features/auth/welcome_seen_controller.dart';
import 'features/auth/change_password_screen.dart';
import 'features/auth/first_login_screen.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/welcome_screen.dart';
import 'features/assistant/assistant_screen.dart';
import 'features/interviews/interviews_screen.dart';
import 'features/requisitions/create_requisition_screen.dart';
import 'features/requisitions/requisitions_screen.dart';
import 'features/support/help_support_screen.dart';
import 'features/customers/customers_screen.dart';
import 'features/customers/nearby_customers_screen.dart';
import 'features/ftod/ftod_screen.dart';
import 'features/ptp/ptp_models.dart' show PtpFilter;
import 'features/ptp/ptp_screen.dart';
import 'features/home/dashboard_screen.dart';
import 'features/home/home_shell.dart';
import 'features/home/module_screens.dart';
import 'features/insights/opening_insights_screen.dart';
import 'features/insights/opening_insights_trigger.dart';
import 'features/leaves/leaves_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/notifications/push_lifecycle.dart';
import 'features/notifications/demo_alert_poller.dart';
import 'features/notifications/push_service.dart';
import 'features/permissions/permission_gate.dart';
import 'features/profile/business_card_screen.dart';
import 'features/profile/my_documents_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/team/team_screen.dart';
import 'features/chat/chat_list_screen.dart';
import 'features/chat/chat_thread_by_id_screen.dart';
import 'features/meetings/meetings_screen.dart';
import 'features/training_team/attendance_screen.dart';
import 'features/training_team/certificates_screen.dart';
import 'features/training_team/content_viewer_screen.dart';
import 'features/training_team/knowledge_hub_screen.dart';
import 'features/training_team/tests_screen.dart';
import 'features/training_team/training_team_home_screen.dart';
import 'features/training_team/training_team_models.dart' show TtHubSection;
import 'features/announcements/announcements_repository.dart';
import 'features/announcements/announcements_screen.dart';
import 'features/announcements/announcement_detail_screen.dart';
import 'features/policies/policies_screen.dart';
import 'features/policies/policy_detail_screen.dart';
import 'features/whistleblower/whistleblower_form_screen.dart';
import 'features/assets/my_assets_screen.dart';
import 'features/assets/asset_scan_screen.dart';
import 'features/payslips/payslips_screen.dart';
import 'features/goals/my_goals_screen.dart';
import 'features/goals/team_target_approvals_screen.dart';
import 'features/performance/my_performance_screen.dart';
import 'features/performance/team_performance_screen.dart';
import 'features/mis/mis_dashboard_screen.dart';
import 'features/mis/mis_collection_screen.dart';
import 'features/mis/mis_portfolio_screen.dart';
import 'features/mis/mis_disbursement_screen.dart';
import 'features/mis/mis_hourly_screen.dart';
import 'features/mis/mis_comparison_screen.dart';
import 'features/mis/mis_analytical_screen.dart';
import 'features/mis/mis_dailyplan_screen.dart';
import 'features/mis/mis_feedback_screen.dart';
import 'features/mis/mis_employees_screen.dart';
import 'features/mis/mis_employee_detail_screen.dart';
import 'features/mis/mis_locations_screen.dart';
import 'features/mis/mis_branch_report_screen.dart';
import 'features/mis/mis_api_client.dart';
import 'features/mis/mis_auth.dart';
import 'features/audit/audit_detail_screen.dart';
import 'features/audit/audit_home_screen.dart';
import 'features/audit/audit_plan_form_screen.dart';
import 'features/helpdesk/helpdesk_tickets_screen.dart';
import 'features/helpdesk/helpdesk_raise_screen.dart';
import 'features/helpdesk/helpdesk_ticket_detail_screen.dart';
import 'features/helpdesk/helpdesk_kb_screen.dart';
import 'features/helpdesk/helpdesk_dashboard_screen.dart';
import 'features/resignation/resignation_screen.dart';
import 'features/travel/travel_models.dart';
import 'features/travel/travel_plans_screen.dart';
import 'features/travel/travel_plan_form_screen.dart';
import 'features/travel/travel_claims_screen.dart';
import 'features/travel/travel_claim_form_screen.dart';
import 'features/travel/travel_claim_detail_screen.dart';
import 'features/travel/travel_approvals_screen.dart';
import 'features/purchase_orders/po_list_screen.dart';
import 'features/purchase_orders/po_form_screen.dart';
import 'features/travel/travel_claim_review_screen.dart';
import 'features/rent_management/rent_list_screen.dart';
import 'features/rent_management/rent_branch_form_screen.dart';
import 'features/rent_management/rent_payable_screen.dart';
import 'features/rent_management/rent_notice_form_screen.dart';
import 'features/rent_management/rent_models.dart' show RentUtilityBill;
import 'features/rent_management/rent_utility_bill_form_screen.dart';
import 'features/rent_management/rent_repository.dart' show isoPeriod;
import 'features/mail_record/mail_list_screen.dart';
import 'features/mail_record/mail_record_form_screen.dart';
import 'features/mail_record/mail_shipment_screen.dart';
import 'features/mail_record/mail_complaint_form_screen.dart';
import 'features/mail_record/mail_complaint_screen.dart';
import 'features/letterhead/letterhead_screen.dart';
import 'features/it_assets/it_asset_models.dart';
import 'features/it_assets/it_assets_screen.dart';
import 'features/it_assets/it_asset_fill_screen.dart';
import 'features/np/np_dashboard_screen.dart';
import 'features/np/np_candidate_form_screen.dart';
import 'features/np/np_candidate_detail_screen.dart';
import 'features/np/np_bgv_screen.dart';
import 'features/np/np_agreement_screen.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final welcome = ref.read(welcomeSeenProvider);

      // Still bootstrapping either flag — or the cached branding whose feature
      // flags decide where a restored session lands — sit on the splash.
      if (auth.isLoading || welcome.isLoading || !ref.read(brandingCacheReadProvider)) {
        return '/splash';
      }

      final loggedIn = auth.asData?.value != null;
      final welcomeSeen = welcome.asData?.value ?? false;
      final loc = state.matchedLocation;

      // Signed-in users never see welcome/login/splash. Leaving them means a
      // fresh login or a restored session: land on /home, or on the opening
      // insights intro when FEATURE_OPENING_INSIGHTS is on (it goes to /home
      // itself when done). See opening_insights_trigger.dart.
      if (loggedIn) {
        if (loc == '/welcome' || loc == '/login' || loc == '/splash') {
          return ref.read(openingInsightsTriggerProvider).entryLocation();
        }
        return null;
      }

      const authRoutes = {
        '/welcome',
        '/login',
        '/first-login',
        '/forgot-password',
      };

      // Signed-out users.
      if (!welcomeSeen) {
        // First-launch flow: pin to /welcome until they tap Get Started.
        if (!authRoutes.contains(loc)) return '/welcome';
        return null;
      }

      // Returning user — skip welcome.
      if (loc == '/splash' || loc == '/welcome') return '/login';
      if (authRoutes.contains(loc)) return null;
      return '/login';
    },
    refreshListenable: _GoRouterRefresh(ref),
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const _SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(
        path: '/login',
        builder: (_, state) {
          final flash = state.extra is String ? state.extra as String : null;
          return LoginScreen(flash: flash);
        },
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, state) => ForgotPasswordScreen(
          initialUsername: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: '/first-login',
        builder: (_, __) => const FirstLoginScreen(),
      ),
      // Opening-insights intro (MTD disbursement · FTOD · PTP + yesterday's
      // FTD dues) shown after login / on resume; stays until the user taps its
      // button. Fades in and out; never shown on top of itself.
      GoRoute(
        path: kOpeningInsightsRoute,
        pageBuilder: (_, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
          child: const OpeningInsightsScreen(),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/business-card',
        builder: (_, __) => const BusinessCardScreen(),
      ),
      GoRoute(
        path: '/profile/documents',
        builder: (_, __) => const MyDocumentsScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (_, __) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/security/devices',
        builder: (_, __) => const RegisteredDevicesScreen(),
      ),
      GoRoute(
        path: '/help-support',
        builder: (_, __) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: '/assistant',
        builder: (_, __) => const AssistantScreen(),
      ),
      GoRoute(
        path: '/interviews',
        builder: (_, __) => const InterviewsScreen(),
      ),
      GoRoute(
        path: '/requisitions',
        builder: (_, __) => const RequisitionsScreen(),
      ),
      GoRoute(
        path: '/requisitions/new',
        builder: (_, __) => const CreateRequisitionScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      // Full-screen (outside the shell) so the map gets the whole viewport and
      // the bottom nav doesn't sit over the customer sheet.
      GoRoute(
        path: '/nearby-customers',
        builder: (_, __) => const NearbyCustomersScreen(),
      ),
      // Collections follow-ups, full-screen like the map so a push/in-app
      // notification tap lands straight on the customer list. '/ptp' takes an
      // optional ?filter=DUE_TODAY|DUE_TOMORROW|BROKEN|UPCOMING|KEPT so a
      // digest can open on the matching chip.
      GoRoute(
        path: '/ptp',
        builder: (_, state) => PtpScreen(
          initialFilter: PtpFilter.fromApi(state.uri.queryParameters['filter']),
        ),
      ),
      // '/ftod' takes an optional ?month=YYYY-MM: an evening digest about late
      // money against last month's dues opens on that month, not this one.
      GoRoute(
        path: '/ftod',
        builder: (_, state) => FtodScreen(
          initialMonth: state.uri.queryParameters['month'],
        ),
      ),
      // NOTE: /chats (the list) lives INSIDE the ShellRoute below so it renders
      // as a bottom-nav tab with the persistent nav bar. Only the thread
      // (/chats/:id) stays top-level as a pushed full-screen route.
      GoRoute(
        path: '/chats/:id',
        builder: (_, state) => ChatThreadByIdScreen(
          conversationId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/my-meetings',
        builder: (_, __) => const MeetingsScreen(),
      ),
      // Training Team (learner side). The retired Trainings module's
      // /my-trainings link now lands here.
      GoRoute(
        path: '/my-trainings',
        redirect: (_, __) => '/training-team',
      ),
      GoRoute(
        path: '/training-team',
        builder: (_, __) => const TrainingTeamHomeScreen(),
        routes: [
          GoRoute(
            path: 'hub',
            builder: (_, __) => const KnowledgeHubScreen(),
          ),
          GoRoute(
            path: 'hub/:section',
            builder: (_, state) => HubSectionScreen(
              section: state.pathParameters['section']!,
              initial: state.extra is TtHubSection ? state.extra as TtHubSection : null,
            ),
          ),
          GoRoute(
            path: 'content/:id',
            builder: (_, state) => ContentViewerScreen(
              contentId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: 'tests',
            builder: (_, __) => const TestsScreen(),
          ),
          GoRoute(
            path: 'tests/:id',
            builder: (_, state) => TestTakeScreen(
              testId: int.parse(state.pathParameters['id']!),
            ),
          ),
          GoRoute(
            path: 'attendance',
            builder: (_, __) => const TtAttendanceScreen(),
          ),
          GoRoute(
            path: 'certificates',
            builder: (_, __) => const TtCertificatesScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/announcements',
        builder: (_, __) => const AnnouncementsScreen(),
      ),
      GoRoute(
        path: '/announcements/:id',
        builder: (_, state) => AnnouncementDetailScreen(
          announcementId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/policies',
        builder: (_, __) => const PoliciesScreen(),
      ),
      GoRoute(
        path: '/policies/:id',
        builder: (_, state) => PolicyDetailScreen(
          policyId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/whistleblower',
        builder: (_, __) => const WhistleblowerFormScreen(),
      ),
      GoRoute(
        path: '/assets',
        builder: (_, __) => const MyAssetsScreen(),
      ),
      GoRoute(
        path: '/assets/scan',
        builder: (_, __) => const AssetScanScreen(),
      ),
      GoRoute(
        path: '/my-payslips',
        builder: (_, __) => const PayslipsScreen(),
      ),
      GoRoute(
        path: '/my-resignation',
        builder: (_, __) => const ResignationScreen(),
      ),
      GoRoute(
        path: '/my-performance',
        builder: (_, __) => const MyPerformanceScreen(),
      ),
      GoRoute(
        path: '/my-goals',
        builder: (_, __) => const MyGoalsScreen(),
      ),
      GoRoute(
        path: '/team-target-approvals',
        builder: (_, __) => const TeamTargetApprovalsScreen(),
      ),
      // ── MIS · Grow With Me analytics (own login gate + backend) ──
      GoRoute(
        path: '/mis',
        builder: (_, __) => const MisScreen(),
      ),
      GoRoute(
        path: '/mis/collection',
        builder: (_, __) => const MisCollectionScreen(),
      ),
      GoRoute(
        path: '/mis/portfolio',
        builder: (_, __) => const MisPortfolioScreen(),
      ),
      GoRoute(
        path: '/mis/disbursement',
        builder: (_, __) => const MisDisbursementScreen(),
      ),
      GoRoute(
        path: '/mis/hourly',
        builder: (_, __) => const MisHourlyScreen(),
      ),
      GoRoute(
        path: '/mis/comparison',
        builder: (_, __) => const MisComparisonScreen(),
      ),
      GoRoute(
        path: '/mis/analytical',
        builder: (_, __) => const MisAnalyticalScreen(),
      ),
      GoRoute(
        path: '/mis/daily-plan',
        builder: (_, __) => const MisDailyPlanScreen(),
      ),
      GoRoute(
        path: '/mis/feedback',
        builder: (_, __) => const MisFeedbackScreen(),
      ),
      GoRoute(
        path: '/mis/locations',
        builder: (_, __) => const MisLocationsScreen(),
      ),
      GoRoute(
        path: '/mis/branch-report',
        builder: (_, __) => const MisBranchReportScreen(),
      ),
      // Static /mis/employees before the ':id' param route.
      GoRoute(
        path: '/mis/employees',
        builder: (_, __) => const MisEmployeesScreen(),
      ),
      GoRoute(
        path: '/mis/employees/:id',
        builder: (_, state) => MisEmployeeDetailScreen(
          empId: Uri.decodeComponent(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/audit',
        builder: (_, __) => const AuditHomeScreen(),
      ),
      // Static /audit/plans/new before the ':id' param route.
      GoRoute(
        path: '/audit/plans/new',
        builder: (_, __) => const AuditPlanFormScreen(),
      ),
      GoRoute(
        path: '/audit/plans/:id',
        builder: (_, state) => AuditDetailScreen(
          planId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ── Helpdesk (Enterprise Service Desk) ──
      GoRoute(
        path: '/helpdesk',
        builder: (_, __) => const HelpdeskTicketsScreen(),
      ),
      GoRoute(
        path: '/helpdesk/raise',
        builder: (_, __) => const HelpdeskRaiseScreen(),
      ),
      GoRoute(
        path: '/helpdesk/tickets/:id',
        builder: (_, state) =>
            HelpdeskTicketDetailScreen(ticketId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/helpdesk/kb',
        builder: (_, __) => const KnowledgeBaseScreen(),
      ),
      GoRoute(
        path: '/helpdesk/kb/:id',
        builder: (_, state) => KbArticleScreen(articleId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/helpdesk/dashboard',
        builder: (_, __) => const HelpdeskDashboardScreen(),
      ),
      // ── Travel Management (employee self-service) ──
      GoRoute(
        path: '/travel/plans',
        builder: (_, __) => const TravelPlansScreen(),
      ),
      GoRoute(
        path: '/travel/plans/new',
        builder: (_, __) => const TravelPlanFormScreen(),
      ),
      GoRoute(
        path: '/travel/plans/edit',
        builder: (_, state) =>
            TravelPlanFormScreen(plan: state.extra as TravelPlan?),
      ),
      GoRoute(
        path: '/travel/claims',
        builder: (_, __) => const TravelClaimsScreen(),
      ),
      // Static sub-routes must precede '/travel/claims/:id' so they aren't
      // captured as an id.
      GoRoute(
        path: '/travel/claims/new',
        builder: (_, __) => const TravelClaimFormScreen(),
      ),
      GoRoute(
        path: '/travel/claims/edit',
        builder: (_, state) =>
            TravelClaimFormScreen(claim: state.extra as TravelClaim?),
      ),
      GoRoute(
        path: '/travel/claims/:id',
        builder: (_, state) => TravelClaimDetailScreen(
          claimId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/travel/approvals',
        builder: (_, __) => const TravelApprovalsScreen(),
      ),
      GoRoute(
        path: '/travel/review/:id',
        builder: (_, state) => TravelClaimReviewScreen(
          claimId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ── Admin Tools · Purchase Orders ──
      GoRoute(
        path: '/admin/purchase-orders',
        builder: (_, __) => const PoListScreen(),
      ),
      // Static sub-route must precede '/admin/purchase-orders/:id' so it
      // isn't captured as an id.
      GoRoute(
        path: '/admin/purchase-orders/new',
        builder: (_, __) => const PoFormScreen(),
      ),
      GoRoute(
        path: '/admin/purchase-orders/:id',
        builder: (_, state) => PoFormScreen(
          poId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ── Admin Tools · Rent Management ──
      GoRoute(
        path: '/admin/rent',
        builder: (_, __) => const RentListScreen(),
      ),
      // Static sub-routes must precede any '/admin/rent/.../:id' route so
      // they aren't captured as an id.
      GoRoute(
        path: '/admin/rent/branches/new',
        builder: (_, __) => const RentBranchFormScreen(),
      ),
      GoRoute(
        path: '/admin/rent/branches/:id',
        builder: (_, state) => RentBranchFormScreen(
          branchId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/admin/rent/payable/:id',
        builder: (_, state) => RentPayableScreen(
          payableId: int.parse(state.pathParameters['id']!),
          period: state.uri.queryParameters['period'] ?? isoPeriod(DateTime.now()),
        ),
      ),
      GoRoute(
        path: '/admin/rent/notices/new',
        builder: (_, __) => const RentNoticeFormScreen(),
      ),
      GoRoute(
        path: '/admin/rent/utility-bills/new',
        builder: (_, state) => RentUtilityBillFormScreen(bill: state.extra is RentUtilityBill ? state.extra as RentUtilityBill : null),
      ),
      // ── Admin Tools · Mail Record ──
      GoRoute(
        path: '/admin/mail',
        builder: (_, __) => const MailListScreen(),
      ),
      // Static sub-routes must precede any '/admin/mail/.../:id' route so
      // they aren't captured as an id.
      GoRoute(
        path: '/admin/mail/records/new',
        builder: (_, __) => const MailRecordFormScreen(),
      ),
      GoRoute(
        path: '/admin/mail/records/:id',
        builder: (_, state) => MailRecordFormScreen(
          recordId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/admin/mail/shipments/new',
        builder: (_, __) => const MailShipmentScreen(),
      ),
      GoRoute(
        path: '/admin/mail/complaints/new',
        builder: (_, __) => const MailComplaintFormScreen(),
      ),
      GoRoute(
        path: '/admin/mail/complaints/:id',
        builder: (_, state) => MailComplaintScreen(
          complaintId: int.parse(state.pathParameters['id']!),
        ),
      ),
      // ── Admin Tools · Letter Head ──
      GoRoute(
        path: '/admin/letterhead',
        builder: (_, __) => const LetterheadScreen(),
      ),
      // ── Admin Tools · IT Assets (fill-only on mobile; authoring is web-only) ──
      GoRoute(
        path: '/admin/it-assets',
        builder: (_, __) => const ItAssetsScreen(),
      ),
      GoRoute(
        path: '/admin/it-assets/:id/fill',
        builder: (_, state) => ItAssetFillScreen(entry: state.extra as ItAssetFormEntry),
      ),
      // ── NP (Navachetana Prathinidhi) Onboarding ──
      // 13-step BM→AM→DM→OPS workflow over /api/np. Static '/new' precedes
      // the ':id' routes so it isn't captured as an id.
      GoRoute(
        path: '/tasks/reviews',
        builder: (_, __) => const TaskReviewsScreen(),
      ),
      GoRoute(
        path: '/np',
        builder: (_, __) => const NpDashboardScreen(),
      ),
      GoRoute(
        path: '/np/candidates/new',
        builder: (_, __) => const NpCandidateFormScreen(),
      ),
      GoRoute(
        path: '/np/candidates/:id',
        builder: (_, state) => NpCandidateDetailScreen(
          candidateId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/np/candidates/:id/edit',
        builder: (_, state) => NpCandidateFormScreen(
          candidateId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/np/candidates/:id/bgv',
        builder: (_, state) => NpBgvScreen(
          candidateId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/np/candidates/:id/agreement',
        builder: (_, state) => NpAgreementScreen(
          candidateId: int.parse(state.pathParameters['id']!),
        ),
      ),
      ShellRoute(
        builder: (_, __, child) => HomeShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const DashboardScreen()),
          GoRoute(
            path: '/attendance',
            builder: (_, __) => const AttendanceScreen(),
          ),
          GoRoute(path: '/leaves', builder: (_, __) => const LeavesScreen()),
          GoRoute(path: '/tasks', builder: (_, __) => const CustomerTasksHub()),
          GoRoute(path: '/chats', builder: (_, __) => const ChatListScreen()),
          GoRoute(path: '/team', builder: (_, __) => const TeamScreen()),
          GoRoute(path: '/performance', builder: (_, __) => const TeamPerformanceScreen()),
          GoRoute(path: '/hrms', builder: (_, __) => const HrmsScreen()),
          GoRoute(path: '/payroll', builder: (_, __) => const PayrollScreen()),
          GoRoute(path: '/more', builder: (_, __) => const MoreScreen()),
        ],
      ),
    ],
  );
});

class _GoRouterRefresh extends ChangeNotifier {
  _GoRouterRefresh(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(welcomeSeenProvider, (_, __) => notifyListeners());
    ref.listen(brandingCacheReadProvider, (_, __) => notifyListeners());
  }
}

/// App-opening splash. Shown by the router while auth/welcome flags bootstrap;
/// the redirect then sends the user to Home (logged in) or Login/Welcome
/// (logged out). Navigation lives in the router — this only renders the
/// branded loader, replacing the old blank/gradient spinner.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  // No onFinish — the router redirect moves off /splash once auth/welcome
  // finish bootstrapping, so navigation stays exactly as before.
  @override
  Widget build(BuildContext context) => const Nava360SplashScreen();
}

class HrmsApp extends ConsumerWidget {
  const HrmsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    // Rebuild the whole tree (incl. ThemeData built from the runtime-mutable
    // AppColors tokens) whenever fresh company branding arrives.
    final branding = ref.watch(brandingProvider);
    // Warm the opening-insights character's first frame so the intro's
    // animation starts on its first frame (no-op once cached).
    if (openingInsightsEnabled(branding)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) precacheOpeningInsightsCharacter(context);
      });
    }
    // Activate the auth → side-effect bindings once at the app root.
    ref.watch(locationLifecycleProvider);
    ref.watch(pushLifecycleProvider);
    ref.watch(demoAlertPollerProvider);
    // Opening-insights intro: resume-after-5-min trigger + notification-tap
    // precedence. Every push tap below goes through it so a tap skips/ends the
    // intro and still lands on its screen.
    final insights = ref.watch(openingInsightsTriggerProvider)
      ..attachRouter(router);
    void openFromPush(String route) => insights.openFromNotification(route);
    // On any 401, clear credentials and bounce to /login. Set once (??=) so
    // rebuilds don't re-wire it. Read the notifier lazily inside the callback so
    // we always hit the live controller.
    final api = ref.read(apiClientProvider);
    api.onUnauthorized ??= () {
      ref.read(authControllerProvider.notifier).sessionExpired();
    };
    // On a MIS 401, drop just the MIS session (its own backend/token) so the MIS
    // gate re-authenticates without signing the user out of the whole app.
    final misApi = ref.read(misApiClientProvider);
    misApi.onUnauthorized ??= () {
      ref.read(misAuthControllerProvider.notifier).sessionExpired();
    };
    // Eagerly mirror the nava360 login into the MIS (Grow With Me) session so any
    // MIS screen works from anywhere in the app's nav — not just the MIS
    // dashboard gate. No-ops when already signed in as the same user. The emp id
    // is resolved from the login response (username OR email — a few accounts
    // carry an email/lowercased code as username, which broke the derivation).
    ref.listen(authUserProvider, (_, next) {
      final id = misEmpIdFromIdentity(
        username: next?.username,
        email: next?.email,
      );
      if (id.isNotEmpty) {
        ref.read(misAuthControllerProvider.notifier).ensureAutoLogin(id);
      }
    });
    final misIdentity = ref.read(authUserProvider);
    final misEmpId = misEmpIdFromIdentity(
      username: misIdentity?.username,
      email: misIdentity?.email,
    );
    if (misEmpId.isNotEmpty) {
      // Deferred: ensureAutoLogin mutates provider state, which is not allowed
      // synchronously from build.
      Future(() {
        ref.read(misAuthControllerProvider.notifier).ensureAutoLogin(misEmpId);
      });
    }
    // Let push-notification taps deep-link into a chat thread.
    ref.read(pushServiceProvider).onOpenChat = (id) => openFromPush('/chats/$id');
    // …and into an announcement.
    ref.read(pushServiceProvider).onOpenAnnouncement =
        (id) => openFromPush('/announcements/$id');
    // Every announcement-push tap is reported (fire-and-forget) so admins can
    // see who clicked — including notification-only nudges that never appear
    // in the announcements list.
    ref.read(pushServiceProvider).onAnnouncementTapped = (id) {
      ref
          .read(announcementsRepositoryProvider)
          .markOpened(id)
          .catchError((Object _) {});
    };
    // …and into a company policy.
    ref.read(pushServiceProvider).onOpenPolicy =
        (id) => openFromPush('/policies/$id');
    // …and into the employee's assets (asset assignment / warranty pushes).
    ref.read(pushServiceProvider).onOpenAssets = () => openFromPush('/assets');
    // …and to any explicit in-app route a push carries (announcement actions).
    ref.read(pushServiceProvider).onOpenRoute = openFromPush;
    return MaterialApp.router(
      title: branding.productName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
      // Gate the app behind, in order:
      //   1. PermissionGate — once signed in, a hard wall until location
      //      ("Allow all the time"), battery-optimisation exemption and
      //      notifications are all granted (pass-through while signed out).
      //   2. InAppUpdateGate — Google Play's native in-app update flow.
      //   3. BiometricEnrollGate — offers biometric enrollment once, right after
      //      a fresh password login (no-op otherwise).
      //   ProTextDensity (outermost) scales text for narrow phones.
      builder: (context, child) => ProTextDensity(
        child: PermissionGate(
          child: InAppUpdateGate(
            child: BiometricEnrollGate(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }
}
