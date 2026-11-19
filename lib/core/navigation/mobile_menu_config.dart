import 'package:flutter/material.dart';

import '../../features/auth/auth_models.dart';
import '../branding.dart';

/// ───────────────────────────────────────────────────────────────────────────
///  CENTRALIZED MOBILE NAVIGATION — single source of truth for the bottom nav
///  and every module screen (HRMS / Payroll / My Team / More).
///
///  The mobile app is **employee + manager self-service only**. Admin, IT/Admin,
///  master-data, role/permission/branch/department/designation setup, payroll
///  processing and monitoring dashboards are WEB-ONLY and never appear here
///  (`webOnly: true` / `mobileAllowed: false`).
///
///  `home_shell.dart` and the module screens READ from this file — do not
///  hardcode menu tiles in the UI. GoRouter route definitions stay in app.dart.
/// ───────────────────────────────────────────────────────────────────────────

enum MobileModule { home, hrms, payroll, team, mis, more }

class MobileMenuItem {
  final String key;
  final String label;
  final String route;
  final IconData icon;
  final MobileModule module;
  final int order;

  /// Visible if the user holds ANY of these (empty ⇒ no permission needed).
  final List<String> requiredPermissions;

  /// Visibility by audience.
  final bool employeeAllowed;
  final bool managerAllowed;

  /// Platform scoping. `webOnly` or `mobileAllowed == false` ⇒ never on mobile.
  final bool webOnly;
  final bool mobileAllowed;

  /// Root entries rendered in the bottom navigation bar.
  final bool showInBottomNav;

  /// Runtime feature flag (SettingKey name, e.g. `FEATURE_CHAT`) — hidden when
  /// the deployment turns it off via /api/public/branding.
  final String? featureFlag;

  /// Opt-in flag: show only when the backend explicitly publishes
  /// [featureFlag] as `true`. For features whose endpoints older backends do
  /// not have — a missing key there must hide the entry, not show a screen
  /// that can only fail. Other flags keep "on unless explicitly false".
  final bool featureFlagDefaultOff;

  /// Backend module code (web menuConfig top-level key, e.g. `helpdesk`)
  /// gating this item through ENABLED_MODULES. Defaults to the code of the
  /// item's own [module]; set explicitly for items that belong to a different
  /// web module (helpdesk/audit entries living under the HRMS grid).
  final String? moduleCode;

  const MobileMenuItem({
    required this.key,
    required this.label,
    required this.route,
    required this.icon,
    required this.module,
    this.order = 0,
    this.requiredPermissions = const [],
    this.employeeAllowed = true,
    this.managerAllowed = true,
    this.webOnly = false,
    this.mobileAllowed = true,
    this.showInBottomNav = false,
    this.featureFlag,
    this.featureFlagDefaultOff = false,
    this.moduleCode,
  });
}

/// ENABLED_MODULES code for a mobile module (matches the web menuConfig
/// top-level keys); null = never toggled off.
String? _moduleCodeOf(MobileModule m) {
  switch (m) {
    case MobileModule.hrms:
      return 'hrms';
    case MobileModule.payroll:
      return 'payroll';
    case MobileModule.mis:
      return 'mis';
    default:
      return null;
  }
}

const List<MobileMenuItem> kMobileMenu = [
  // ── Bottom-nav roots ──
  // Bottom nav: Home · Tasks · My Team* · More. (HRMS & Payroll are NOT bottom-nav
  // tabs — they remain accessible from the drawer's HRMS / PAYROLL sections.)
  MobileMenuItem(key: 'home', label: 'Home', route: '/home', icon: Icons.home_rounded, module: MobileModule.home, order: 0, showInBottomNav: true),
  MobileMenuItem(key: 'nav.tasks', label: 'Tasks', route: '/tasks', icon: Icons.task_alt_rounded, module: MobileModule.hrms, order: 1, showInBottomNav: true),
  MobileMenuItem(key: 'team', label: 'My Team', route: '/team', icon: Icons.supervisor_account_rounded, module: MobileModule.team, order: 3, employeeAllowed: false, showInBottomNav: true),
  // Performance replaces the old "More" bottom-nav tab. Visible to everyone: it shows
  // the user's own scorecard plus (for managers/HR) their direct+indirect downline.
  // The More MODULE screen (/more) and its items remain reachable from the drawer.
  MobileMenuItem(key: 'nav.performance', label: 'Performance', route: '/performance', icon: Icons.insights_rounded, module: MobileModule.hrms, order: 4, showInBottomNav: true),

  // ── HRMS module cards ──
  // Dashboard (= Home) is surfaced as the drawer's top tile / Home tab, not an HRMS item.
  // AI Assistant intentionally has no menu entry — it's the sparkle button
  // at the top-right of the Home screen app bar (home_shell._AssistantButton),
  // still gated by FEATURE_AI_ASSISTANT.
  MobileMenuItem(key: 'hrms.profile', label: 'My Profile', route: '/profile', icon: Icons.person_rounded, module: MobileModule.hrms, order: 2),
  // My Business Card intentionally has no menu entry — it lives inside
  // My Profile (Documents section), next to My documents.
  MobileMenuItem(key: 'hrms.attendance', label: 'Attendance', route: '/attendance', icon: Icons.fingerprint_rounded, module: MobileModule.hrms, order: 3),
  MobileMenuItem(key: 'hrms.leaves', label: 'Leaves', route: '/leaves', icon: Icons.event_available_rounded, module: MobileModule.hrms, order: 4),
  MobileMenuItem(key: 'hrms.tasks', label: 'Tasks', route: '/tasks', icon: Icons.task_alt_rounded, module: MobileModule.hrms, order: 5),
  // Field tool: authorised customers around the employee, on a map. Hidden when
  // the company turns the feature off, and further narrowed server-side to the
  // employee's own branches and book.
  MobileMenuItem(key: 'hrms.nearbyCustomers', label: 'Nearby Customers', route: '/nearby-customers', icon: Icons.person_pin_circle_rounded, module: MobileModule.hrms, order: 6, requiredPermissions: ['CUSTOMER_NEARBY_VIEW'], featureFlag: 'FEATURE_NEARBY_CUSTOMERS'),
  // Collections field work, next to Nearby Customers. No permission gate on
  // purpose: field officers hold no CRM_* permission, and /api/crm-ptp/mine
  // and /api/ftod/mine scope every caller server-side (own customers → branch
  // → all). Each deployment switches them on via its feature flag — opt-in,
  // since that flag is the only gate and a backend not yet upgraded publishes
  // no key at all (and has no /api/crm-ptp or /api/ftod to call).
  MobileMenuItem(key: 'hrms.ptpFollowups', label: 'PTP Follow-ups', route: '/ptp', icon: Icons.handshake_rounded, module: MobileModule.hrms, order: 6, featureFlag: 'FEATURE_CRM_PTP', featureFlagDefaultOff: true),
  MobileMenuItem(key: 'hrms.ftodCollections', label: 'FTOD Collections', route: '/ftod', icon: Icons.calendar_month_rounded, module: MobileModule.hrms, order: 6, featureFlag: 'FEATURE_FTOD', featureFlagDefaultOff: true),
  // Chats is a bottom-nav root (order 2) — NOT a drawer/HRMS-grid item.
  // showInBottomNav also excludes it from menuFor()/allMenuItems(), so it no
  // longer appears in the left navigation menu.
  MobileMenuItem(key: 'hrms.chats', label: 'Chats', route: '/chats', icon: Icons.chat_rounded, module: MobileModule.hrms, order: 2, showInBottomNav: true, featureFlag: 'FEATURE_CHAT'),
  MobileMenuItem(key: 'hrms.interviews', label: 'My Interviews', route: '/interviews', icon: Icons.event_note_rounded, module: MobileModule.hrms, order: 7, requiredPermissions: ['INTERVIEW_VIEW']),
  MobileMenuItem(key: 'hrms.requisitions', label: 'Job Requisitions', route: '/requisitions', icon: Icons.work_outline_rounded, module: MobileModule.hrms, order: 8, requiredPermissions: ['REQUISITION_VIEW']),
  MobileMenuItem(key: 'hrms.helpdesk', label: 'Helpdesk', route: '/helpdesk', icon: Icons.support_agent_rounded, module: MobileModule.hrms, order: 8, requiredPermissions: ['HELPDESK_CREATE_TICKET'], moduleCode: 'helpdesk'),
  // Knowledge Base lives under More (moved from HRMS 2026-07-04).
  // Helpdesk Dashboard intentionally removed from the mobile drawer (2026-07-04)
  // — it stays a web-only view; the /helpdesk/dashboard route still exists for
  // deep links if ever needed.
  // Travel entries are role-gated: hidden unless the user's roles grant a
  // travel-claim / travel-plan permission (any of create/view).
  MobileMenuItem(key: 'hrms.travelClaims', label: 'Travel Claims', route: '/travel/claims', icon: Icons.flight_takeoff_rounded, module: MobileModule.hrms, order: 9, requiredPermissions: ['TRAVEL_CLAIM_CREATE', 'TRAVEL_CLAIM_VIEW']),
  MobileMenuItem(key: 'hrms.travelPlans', label: 'Travel Plans', route: '/travel/plans', icon: Icons.luggage_rounded, module: MobileModule.hrms, order: 10, requiredPermissions: ['TRAVEL_PLAN_CREATE', 'TRAVEL_PLAN_VIEW']),
  // Admin Tools · Purchase Orders — first of the four ported office-admin apps
  // (rent, mail, purchase orders, letterhead) to reach mobile. Same
  // ADMIN_PO_VIEW gate as the web sidebar entry; moduleCode matches the web
  // top-level "adminTools" menuConfig key for the ENABLED_MODULES toggle.
  MobileMenuItem(key: 'hrms.purchaseOrders', label: 'Purchase Orders', route: '/admin/purchase-orders', icon: Icons.receipt_long_rounded, module: MobileModule.hrms, order: 10, requiredPermissions: ['ADMIN_PO_VIEW'], moduleCode: 'adminTools'),
  // Admin Tools · Rent Management — second of the four ported office-admin apps
  // (rent, mail, purchase orders, letterhead) to reach mobile. Same
  // ADMIN_RENT_VIEW gate as the web sidebar entry; moduleCode matches the web
  // top-level "adminTools" menuConfig key for the ENABLED_MODULES toggle.
  MobileMenuItem(key: 'hrms.rentManagement', label: 'Rent Management', route: '/admin/rent', icon: Icons.home_work_rounded, module: MobileModule.hrms, order: 10, requiredPermissions: ['ADMIN_RENT_VIEW'], moduleCode: 'adminTools'),
  // Admin Tools · Mail Record — third of the four ported office-admin apps
  // (rent, mail, purchase orders, letterhead) to reach mobile. Same
  // ADMIN_MAIL_VIEW gate as the web sidebar entry; moduleCode matches the web
  // top-level "adminTools" menuConfig key for the ENABLED_MODULES toggle.
  MobileMenuItem(key: 'hrms.mailRecord', label: 'Mail Record', route: '/admin/mail', icon: Icons.mail_rounded, module: MobileModule.hrms, order: 10, requiredPermissions: ['ADMIN_MAIL_VIEW'], moduleCode: 'adminTools'),
  // Admin Tools · Letter Head — fourth and last of the ported office-admin apps
  // (rent, mail, purchase orders, letterhead) to reach mobile. Same
  // ADMIN_LETTERHEAD_VIEW gate as the web sidebar entry; moduleCode matches the
  // web top-level "adminTools" menuConfig key for the ENABLED_MODULES toggle.
  MobileMenuItem(key: 'hrms.letterhead', label: 'Letter Head', route: '/admin/letterhead', icon: Icons.description_rounded, module: MobileModule.hrms, order: 10, requiredPermissions: ['ADMIN_LETTERHEAD_VIEW'], moduleCode: 'adminTools'),
  // ADMIN_IT_ASSET_VIEW/FILL as the web sidebar entry; moduleCode matches the
  // web Admin Tools group so a company that disables it there also loses it here.
  MobileMenuItem(key: 'hrms.itAssets', label: 'IT Assets', route: '/admin/it-assets', icon: Icons.laptop_mac_rounded, module: MobileModule.hrms, order: 10, requiredPermissions: ['ADMIN_IT_ASSET_VIEW', 'ADMIN_IT_ASSET_FILL'], moduleCode: 'adminTools'),
  MobileMenuItem(key: 'hrms.announcements', label: 'Announcements', route: '/announcements', icon: Icons.campaign_rounded, module: MobileModule.hrms, order: 11),
  MobileMenuItem(key: 'hrms.policies', label: 'Policies', route: '/policies', icon: Icons.description_rounded, module: MobileModule.hrms, order: 12),
  MobileMenuItem(key: 'hrms.meetings', label: 'My Meetings', route: '/my-meetings', icon: Icons.event_rounded, module: MobileModule.hrms, order: 13),
  // Training Team — learner side of the Nava Learning port (Knowledge Hub,
  // Certification Program, attendance, certificates). Admin stays on web.
  MobileMenuItem(key: 'hrms.trainingTeam', label: 'Training Team', route: '/training-team', icon: Icons.school_rounded, module: MobileModule.hrms, order: 14, requiredPermissions: ['TT_LEARN_OWN']),
  MobileMenuItem(key: 'hrms.assets', label: 'My Assets', route: '/assets', icon: Icons.devices_other_rounded, module: MobileModule.hrms, order: 15),
  MobileMenuItem(key: 'hrms.resignation', label: 'My Resignation', route: '/my-resignation', icon: Icons.logout_rounded, module: MobileModule.hrms, order: 16),
  MobileMenuItem(key: 'hrms.performance', label: 'My Performance', route: '/my-performance', icon: Icons.insights_rounded, module: MobileModule.hrms, order: 17, requiredPermissions: ['VIEW_SELF_PERFORMANCE']),
  // Appraisal KPA/KRA/KPI goals — distinct from 'hrms.performance' above, which
  // is the FO scorecard. Self-service: every employee sees their own goals, so
  // no permission gate (the endpoint scopes to the caller's employee id).
  MobileMenuItem(key: 'hrms.goals', label: 'My Goals', route: '/my-goals', icon: Icons.flag_rounded, module: MobileModule.hrms, order: 17),
  // Supervisor counterpart: approve target changes requested by direct reports.
  // Manager-only — the endpoint additionally refuses any caller who is not the
  // manager whose queue is being read.
  MobileMenuItem(key: 'hrms.targetApprovals', label: 'Target Approvals', route: '/team-target-approvals', icon: Icons.fact_check_rounded, module: MobileModule.hrms, order: 18, employeeAllowed: false, requiredPermissions: ['PERFORMANCE_SCORE_REVIEW']),
  MobileMenuItem(key: 'hrms.audit', label: 'Internal Audit', route: '/audit', icon: Icons.fact_check_rounded, module: MobileModule.hrms, order: 18, requiredPermissions: ['AUDIT_PERFORM', 'AUDIT_VIEW_BRANCH', 'AUDIT_VIEW_HIERARCHY', 'AUDIT_VIEW_ALL', 'AUDIT_BM_COMPLIANCE', 'AUDIT_VERIFY'], moduleCode: 'audit'),
  // NP (Navachetana Prathinidhi) Onboarding — the 13-step BM→AM→DM→OPS
  // candidate workflow. Same NP_CANDIDATE_VIEW gate as the web sidebar; the
  // server further narrows the list to the caller's NP scope. moduleCode
  // matches the web top-level "np" menuConfig key; the per-company on/off
  // switch is App Settings → Features → NP Onboarding.
  // Task review desk: branch-scoped submissions (TASK_REVIEW_BRANCH) and the caller's own
  // review queue incl. reportees on "show review to hierarchy" templates (TASK_REVIEW).
  MobileMenuItem(key: 'hrms.taskReviews', label: 'Task Reviews', route: '/tasks/reviews', icon: Icons.rate_review_rounded, module: MobileModule.hrms, order: 18, requiredPermissions: ['TASK_REVIEW_BRANCH', 'TASK_REVIEW']),
  MobileMenuItem(key: 'hrms.npOnboarding', label: 'NP Onboarding', route: '/np', icon: Icons.person_add_alt_1_rounded, module: MobileModule.hrms, order: 19, requiredPermissions: ['NP_CANDIDATE_VIEW'], moduleCode: 'np', featureFlag: 'FEATURE_NP_ONBOARDING'),
  // Whistleblower is intentionally NOT in the menu — reached via the dashboard's
  // "Report a concern" button (keeps the reporting entry low-profile).

  // ── MIS · Grow With Me module (its OWN module, not under HRMS) ──
  // A separate backend + auto-login (derived from the nava360 identity).
  // Always visible in the drawer regardless of the user's permissions (no
  // MIS_VIEW gate) — the backend/API calls behind each screen still enforce
  // their own access control. Order mirrors the website's MIS menu.
  MobileMenuItem(key: 'mis.dashboard', label: 'Dashboard', route: '/mis', icon: Icons.dashboard_rounded, module: MobileModule.mis, order: 1),
  MobileMenuItem(key: 'mis.portfolio', label: 'Portfolio', route: '/mis/portfolio', icon: Icons.pie_chart_rounded, module: MobileModule.mis, order: 2),
  MobileMenuItem(key: 'mis.collection', label: 'Collection', route: '/mis/collection', icon: Icons.payments_rounded, module: MobileModule.mis, order: 3),
  MobileMenuItem(key: 'mis.disbursement', label: 'Disbursement', route: '/mis/disbursement', icon: Icons.account_balance_rounded, module: MobileModule.mis, order: 4),
  MobileMenuItem(key: 'mis.hourly', label: 'Hourly', route: '/mis/hourly', icon: Icons.schedule_rounded, module: MobileModule.mis, order: 5),
  MobileMenuItem(key: 'mis.comparison', label: 'Comparison', route: '/mis/comparison', icon: Icons.compare_arrows_rounded, module: MobileModule.mis, order: 6),
  MobileMenuItem(key: 'mis.analytical', label: 'Analytical', route: '/mis/analytical', icon: Icons.query_stats_rounded, module: MobileModule.mis, order: 7),
  MobileMenuItem(key: 'mis.dailyPlan', label: 'Daily Report', route: '/mis/daily-plan', icon: Icons.edit_note_rounded, module: MobileModule.mis, order: 8),
  MobileMenuItem(key: 'mis.feedback', label: 'Feedback', route: '/mis/feedback', icon: Icons.forum_rounded, module: MobileModule.mis, order: 9),
  // Per-branch report card — auto-scoped by the API: a BM/FO only ever sees
  // their own branch here (mirrors the web sidebar's Branch Report entry).
  MobileMenuItem(key: 'mis.branchReport', label: 'Branch Report', route: '/mis/branch-report', icon: Icons.assessment_rounded, module: MobileModule.mis, order: 10),
  MobileMenuItem(key: 'mis.employees', label: 'Directory', route: '/mis/employees', icon: Icons.contacts_rounded, module: MobileModule.mis, order: 11),
  MobileMenuItem(key: 'mis.locations', label: 'Locations', route: '/mis/locations', icon: Icons.map_rounded, module: MobileModule.mis, order: 12),

  // ── Payroll module cards (self-service only) ──
  MobileMenuItem(key: 'pay.payslips', label: 'My Payslips', route: '/my-payslips', icon: Icons.receipt_long_rounded, module: MobileModule.payroll, order: 1),
  MobileMenuItem(key: 'pay.salary', label: 'Salary Details', route: '/my-payslips', icon: Icons.account_balance_wallet_rounded, module: MobileModule.payroll, order: 2),
  MobileMenuItem(key: 'pay.taxdocs', label: 'Tax Documents', route: '/my-payslips', icon: Icons.folder_shared_rounded, module: MobileModule.payroll, order: 3, requiredPermissions: ['ITR_DOCUMENT_VIEW_MY']),
  MobileMenuItem(key: 'pay.taxdecl', label: 'Tax Declaration', route: '/my-payslips', icon: Icons.edit_document, module: MobileModule.payroll, order: 4),
  MobileMenuItem(key: 'pay.pfesi', label: 'PF / ESI Info', route: '/my-payslips', icon: Icons.savings_rounded, module: MobileModule.payroll, order: 5),

  // ── My Team module cards (managers only) ──
  MobileMenuItem(key: 'team.dashboard', label: 'Team Dashboard', route: '/team', icon: Icons.dashboard_customize_rounded, module: MobileModule.team, order: 1, employeeAllowed: false),
  MobileMenuItem(key: 'team.members', label: 'Team Members', route: '/team', icon: Icons.badge_rounded, module: MobileModule.team, order: 2, employeeAllowed: false, requiredPermissions: ['EMPLOYEE_VIEW']),
  MobileMenuItem(key: 'team.attendance', label: 'Team Attendance', route: '/team', icon: Icons.how_to_reg_rounded, module: MobileModule.team, order: 3, employeeAllowed: false),
  MobileMenuItem(key: 'team.leaves', label: 'Team Leaves', route: '/team', icon: Icons.event_busy_rounded, module: MobileModule.team, order: 4, employeeAllowed: false),
  MobileMenuItem(key: 'team.tasks', label: 'Team Tasks', route: '/team', icon: Icons.assignment_ind_rounded, module: MobileModule.team, order: 5, employeeAllowed: false, requiredPermissions: ['TASK_VIEW']),
  MobileMenuItem(key: 'team.approvals', label: 'Team Approvals', route: '/team', icon: Icons.fact_check_rounded, module: MobileModule.team, order: 6, employeeAllowed: false),
  MobileMenuItem(key: 'team.travelApprovals', label: 'Travel Approvals', route: '/travel/approvals', icon: Icons.connecting_airports_rounded, module: MobileModule.team, order: 7, employeeAllowed: false, requiredPermissions: ['TRAVEL_CLAIM_APPROVE']),
  MobileMenuItem(key: 'team.hierarchy', label: 'Hierarchy', route: '/team', icon: Icons.account_tree_rounded, module: MobileModule.team, order: 8, employeeAllowed: false),

  // ── More ──
  MobileMenuItem(key: 'more.notifications', label: 'Notifications', route: '/notifications', icon: Icons.notifications_rounded, module: MobileModule.more, order: 1),
  MobileMenuItem(key: 'more.password', label: 'Change Password', route: '/change-password', icon: Icons.lock_rounded, module: MobileModule.more, order: 2),
  MobileMenuItem(key: 'more.support', label: 'Help / Support', route: '/help-support', icon: Icons.help_rounded, module: MobileModule.more, order: 3),
  MobileMenuItem(key: 'more.helpdeskKb', label: 'Knowledge Base', route: '/helpdesk/kb', icon: Icons.menu_book_rounded, module: MobileModule.more, order: 4, moduleCode: 'helpdesk'),
];

/// True when the signed-in user may see manager-only entries. Heuristic (until
/// the backend exposes employeeType/reporteeCount on mobile): Admin, or anyone
/// holding EMPLOYEE_VIEW (HR / MANAGER / custom managerial roles).
bool isManagerUser(AuthUser? user) =>
    (user?.hasRole(const {'ADMIN'}) ?? false) ||
    (user?.hasPermission('EMPLOYEE_VIEW') ?? false);

bool _passesPermissions(MobileMenuItem m, AuthUser? user) =>
    m.requiredPermissions.isEmpty ||
    m.requiredPermissions.any((p) => user?.hasPermission(p) ?? false);

bool _visible(MobileMenuItem m, AuthUser? user, bool isManager) {
  if (m.webOnly || !m.mobileAllowed) return false; // (1) drop web-only
  // (2) runtime deployment config (/api/public/branding): module toggles +
  // feature flags — same semantics as the web's moduleEnabled/featureEnabled.
  final branding = Branding.current;
  final code = m.moduleCode ?? _moduleCodeOf(m.module);
  if (code != null && !branding.moduleEnabled(code)) return false;
  if (m.featureFlag != null) {
    final on = m.featureFlagDefaultOff
        ? branding.features[m.featureFlag!] == true
        : branding.featureEnabled(m.featureFlag!);
    if (!on) return false;
  }
  if (!m.employeeAllowed && !isManager) return false; // manager-only gate
  if (!m.managerAllowed && isManager) return false;
  return _passesPermissions(m, user); // (3) ANY-of permission
}

/// Cards for a module, filtered for the user and sorted by order. (5)
List<MobileMenuItem> menuFor(MobileModule module, AuthUser? user) {
  final isManager = isManagerUser(user);
  final list = kMobileMenu
      .where((m) => m.module == module && !m.showInBottomNav && _visible(m, user, isManager))
      .toList()
    ..sort((a, b) => a.order.compareTo(b.order));
  return list;
}

/// Bottom-nav root tabs for the user (My Team hidden for non-managers).
List<MobileMenuItem> bottomNavTabs(AuthUser? user) {
  final isManager = isManagerUser(user);
  return kMobileMenu
      .where((m) => m.showInBottomNav && _visible(m, user, isManager))
      .toList()
    ..sort((a, b) => a.order.compareTo(b.order));
}

/// Every visible menu item across modules, flattened (used by the drawer's
/// quick-search). Excludes bottom-nav roots.
List<MobileMenuItem> allMenuItems(AuthUser? user) {
  final isManager = isManagerUser(user);
  return kMobileMenu
      .where((m) => !m.showInBottomNav && _visible(m, user, isManager))
      .toList()
    ..sort((a, b) => a.order.compareTo(b.order));
}

// ─────────────────────────────────────────────────────────────────────────────
//  Module descriptors — the top-level "module list" shown in the drawer. Each
//  entry opens that module's screen (a grid of its menus). Separate from the
//  menu items so module roots never leak into the per-module grids.
// ─────────────────────────────────────────────────────────────────────────────

class MobileModuleInfo {
  final MobileModule module;
  final String label;
  final String route; // module screen route
  final IconData icon;
  final bool managerOnly;
  const MobileModuleInfo({
    required this.module,
    required this.label,
    required this.route,
    required this.icon,
    this.managerOnly = false,
  });
}

const List<MobileModuleInfo> kMobileModules = [
  MobileModuleInfo(module: MobileModule.home, label: 'Home', route: '/home', icon: Icons.home_rounded),
  MobileModuleInfo(module: MobileModule.hrms, label: 'HRMS', route: '/hrms', icon: Icons.groups_rounded),
  MobileModuleInfo(module: MobileModule.payroll, label: 'Payroll', route: '/payroll', icon: Icons.payments_rounded),
  MobileModuleInfo(module: MobileModule.mis, label: 'MIS', route: '/mis', icon: Icons.query_stats_rounded),
  MobileModuleInfo(module: MobileModule.team, label: 'My Team', route: '/team', icon: Icons.supervisor_account_rounded, managerOnly: true),
  MobileModuleInfo(module: MobileModule.more, label: 'More', route: '/more', icon: Icons.more_horiz_rounded),
];

/// Modules visible to the user (My Team only for managers; modules the
/// deployment disabled via ENABLED_MODULES are dropped for everyone).
List<MobileModuleInfo> modulesFor(AuthUser? user) {
  final isManager = isManagerUser(user);
  return kMobileModules.where((m) {
    if (m.managerOnly && !isManager) return false;
    final code = _moduleCodeOf(m.module);
    return code == null || Branding.current.moduleEnabled(code);
  }).toList();
}
