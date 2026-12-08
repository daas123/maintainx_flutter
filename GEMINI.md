# MaintainX Flutter App (`maintain_x`) — Repo Memory

> **Auto-Update Rule:** Whenever screens, navigation, state (`AppStateProvider`), network services, models, or tests change in this repo, update this `GEMINI.md` before finishing the task.

## 1. Tech Stack & Configuration
- **SDK / Packages:** Flutter (`sdk: ^3.9.2`), `provider`, `go_router`, `dio`, `shared_preferences`, `fl_chart`, `google_fonts`, `image_picker`.
- **API Base URL (`lib/core/network/api_service.dart`):** Defaults to `https://maintainx-nodejs.onrender.com/api`; override locally via `--dart-define=API_URL=http://localhost:<PORT>/api`.
- **Network Services (`lib/core/network/`):** `api_service.dart`, `api_endpoints.dart`, `auth_service.dart`, `bill_service.dart`, `committee_service.dart`, `dashboard_service.dart`, `expense_service.dart`, `help_service.dart`, `notice_service.dart`, `payment_service.dart`, `rule_service.dart`.
- **State & Models:** Central `AppStateProvider` (`lib/core/providers/app_state_provider.dart`), models in `lib/models/` (`user_flat.dart`, `committee_member.dart`, `society_event.dart`).

## 2. Navigation & Portal Architecture (`lib/core/router/app_router.dart`)
Two strictly separated shells:
- **Resident Shell (`MainLayout`, `lib/shared/widgets/main_layout.dart`):**
  - Tabs: `/dashboard` (`DashboardScreen`), `/billing` (`BillingScreen`), `/expenses` (`ExpensesScreen`), `/profile` (`ProfileScreen`).
  - Supporting resident routes: `/rules`, `/notices`, `/notice/:title`, `/committee`, `/events`, `/ticket`, `/tickets-history`, `/payment`, `/notifications`, `/flat/:id`, `/bill-detail`, `/expense/:title`.
  - Auth/onboarding routes: `/login`, `/otp`, `/help`, `/verification`, `/search-society`, `/join-flat`.
- **Admin Portal Shell (`AdminLayout`, `lib/features/admin/presentation/widgets/admin_layout.dart`):**
  - Tabs: `/admin/dashboard` (`AdminDashboardScreen`), `/admin/billing` (`AdminBillingScreen`), `/admin/expenses` (`AdminExpensesScreen`), `/admin/controls` (`AdminControlsScreen`: `Approvals`, `Accounts`, `Committee`, `Notices`, `Rules` tabs).

## 3. Critical Invariants & Recent Changes
- **Strict Resident vs Admin View Isolation:**
  - Resident screens (`ExpensesScreen`, `BillingScreen`, `RulesScreen`, `NoticesScreen`) are **strictly read-only** for society management: no `Add Expense`, no `Generate Monthly Bills`, no `Add Rule`/delete, no `+` create notice.
  - `MainLayout` enforces `setAdminMode(false)` on entry, and `AdminDashboardScreen` calls `setAdminMode(false)` before `context.go('/profile')` on avatar/header taps so admin mode never leaks into Resident View.
  - `AdminLayout` syncs `setAdminMode(true)` when `isUserAdmin == true`.
  - Admins switch between portals via Dashboard's `Admin Portal` chip, Profile's Role Switcher (`isUserAdmin`), `CommitteeScreen`'s `Manage` button, or `AdminDashboardScreen`'s `Resident View` chip.
- **Senior-Friendly Admin Billing (`AdminBillingScreen`):**
  - Displays a 2-card summary (`Pending Dues` vs `Collected`), optional wing breakdown (if >1 wing), month filter chips (when >1 month), and labeled `View` / `Remind` / `Logs` pill buttons.
  - **Generate Bills dialog** reads `AppStateProvider.adminBillingMeta` (`/admin/bills`): shows **only eligible months** (registration month up to current month), locks already-generated months with **`Already Generated`**, auto-selects the latest ungenerated month, collapses the 5-item statutory split under `View Standard Bill Split (Optional)`, and displays `lastBillActionMessage` from backend.
- **Auth Flow (`LoginScreen` -> `OtpScreen`):**
  - Mobile + 4-digit OTP (`0000` authenticates any 10-digit number via `/auth/otp-login`; non-`0000` fails). Users without an approved flat route to `/verification` -> `/search-society` -> `/join-flat`.

## 4. Verification Commands (`test/`)
Run tests (note: `flutter` binary may require running outside sandbox if not in sandbox PATH):
```bash
flutter test test/admin_features_test.dart test/full_interactive_ui_audit_test.dart test/resident_view_isolation_test.dart test/auth_flow_test.dart test/recurring_events_ui_test.dart
```
- `test/resident_view_isolation_test.dart` — verifies Resident View never renders `Add Expense`, `Generate Monthly Bills`, `Add Rule`, or create-notice `+`, and `AdminDashboardScreen` avatar tap clears `isAdminMode`.
- `test/admin_features_test.dart` — Admin Billing simplified dialog, registration-month bounds, duplicate-month lock, status change audit logs, onboarding, flat accounts, Admin Controls.
- `test/full_interactive_ui_audit_test.dart`, `test/auth_flow_test.dart`, `test/recurring_events_ui_test.dart`, `test/models_test.dart`, `test/statutory_bill_screen_test.dart`.

## 5. Changelog (Recent)
- **2026-12-08:** Wrapped `SwitchListTile` / `ListTile` cards in dedicated `Material` widgets (`AdminExpensesScreen`, `SearchSocietyScreen`) to fix Flutter 3.50+ `ListTile` inside `DecoratedBox` assertions, and updated `test/full_interactive_ui_audit_test.dart` to scroll `SwitchListTile` and close button into view on phone viewport.
- **2026-12-05:** Isolated Resident View from all admin creation/billing controls (`ExpensesScreen`, `BillingScreen`, `RulesScreen`, `NoticesScreen`, `MainLayout`, `AdminDashboardScreen` avatar tap); simplified `AdminBillingScreen` & `Generate Bills` dialog for elderly Secretary/Chairman with registration-month bounds and already-generated month locking; added `resident_view_isolation_test.dart`.
