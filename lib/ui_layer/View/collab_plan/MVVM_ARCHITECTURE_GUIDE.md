/// MVVM Architecture Enforcement Guide
/// 
/// This document enforces strict architectural separation for the
/// Collaborative Planning Module (UC401 & UC402)
/// 
/// ============================================================================
/// CORE PRINCIPLE: "ONE WAY DEPENDENCY FLOW"
/// ============================================================================
///
/// View → ViewModel → Repository → Services
///  ↓         ↓           ↓          ↓
/// UI      State Mgmt   Orchestration  API/External
///
/// NEVER:
/// ✗ View → Repository
/// ✗ View → Service
/// ✗ ViewModel → Service (only through Repository)
/// ✗ Service → ViewModel (unidirectional dependency)
///
/// ============================================================================
/// LAYER RESPONSIBILITIES
/// ============================================================================
///
/// 1. VIEW LAYER (lib/ui_layer/View/collab_plan/)
/// ───────────────────────────────────────────
/// Files:
///   - collab_plan_main_view.dart (main entry)
///   - tabs/plan_workspace_tab.dart
///   - tabs/plan_history_tab.dart
///   - tabs/plan_groups_tab.dart
///   - tabs/components/*
///   - dialogs/route_display_view.dart
///
/// Responsibilities:
///   • Render UI based on ViewModel state
///   • Handle user interactions and gestures
///   • Call ViewModel methods (ONLY)
///   • Display notifications via notify callback
///   • Show dialogs/snackbars using CollabMessages constants
///
/// Constraints:
///   • NO business logic
///   • NO data persistence
///   • NO direct API calls
///   • NO direct Repository calls
///   • NO direct Service calls
///   • All async operations go through ViewModel
///   • All error handling via ViewModel.errorMessage
///   • All user messages from CollabMessages constants
///
/// Example - CORRECT:
///   onTap: () async {
///     final success = await viewModel.createNewPlan(title, dates);
///     if (success) {
///       notify(CollabMessages.planCreatedSuccess, Colors.green);
///     }
///   }
///
/// Example - WRONG ✗:
///   onTap: () async {
///     final plan = await repository.createTravelPlan(...);  // ✗ Direct repo call
///     final supabase = await supabaseService.insert(...);   // ✗ Direct service call
///   }
///
/// ============================================================================
/// 2. VIEWMODEL LAYER (lib/ui_layer/ViewModel/)
/// ────────────────────────────────────────────
/// Files:
///   - collaborative_planning_view_model.dart
///
/// Responsibilities:
///   • Manage UI state (currentPlan, userPlans, isLoading, etc.)
///   • Coordinate user interactions (no logic, just coordination)
///   • Delegate all data operations to Repository
///   • Handle async operations with loading/error states
///   • Maintain error message state for UI feedback
///   • Notify listeners of state changes (ChangeNotifier)
///
/// Available State:
///   • _currentPlan, _userPlans, _currentGroup, _groupMembers
///   • _section, _dayIndex, _isLoading, _errorMessage
///   • _locationSearchResults, _isSearching, _isExporting
///
/// Available Methods (from ViewModel):
///   • loadUserPlans()
///   • createNewPlan(title, description, startDate, endDate)
///   • openPlan(plan)
///   • deletePlan(planId)
///   • addDayTab(date)
///   • deleteDayTab(day)
///   • addActivity(time, title, location, category, lat, lon, notes, transit)
///   • updateActivity(activity, time, title, location, notes)
///   • deleteActivity(activity)
///   • reorderActivities(oldIndex, newIndex)
///   • searchLocations(query)
///   • calculateDayRoute() → RouteData
///   • createTripGroup(groupName)
///   • joinGroupWithCode(inviteCode)
///   • removeGroupMember(member)
///   • leaveGroup()
///   • exportPlanToPdf()
///   • setSection(section), setDay(index), clearSearch()
///
/// Constraints:
///   • NO UI rendering logic
///   • NO view framework (Flutter) imports except for ChangeNotifier
///   • Repository calls ONLY (not Services)
///   • All operations return success/failure or data
///   • Error messages stored in _errorMessage (NOT thrown as exceptions)
///   • Always call notifyListeners() after state changes
///
/// Example - CORRECT:
///   Future<bool> createNewPlan(...) async {
///     _setLoading(true);
///     try {
///       final plan = await _repository.createTravelPlan(...);
///       if (plan != null) {
///         _currentPlan = plan;
///         _clearError();
///         notifyListeners();  // ← Notify listeners
///         return true;
///       }
///       return false;
///     } catch (e) {
///       _setError('Failed: $e');  // ← Store error, don't throw
///       return false;
///     } finally {
///       _setLoading(false);
///     }
///   }
///
/// Example - WRONG ✗:
///   onCreatePlan: () async {
///     final plan = await _repository.createTravelPlan(...);
///     showDialog(...);  // ✗ UI rendering in ViewModel
///     launch('https://...');  // ✗ Platform calls
///     throw Exception('Error');  // ✗ Exceptions, not state
///   }
///
/// ============================================================================
/// 3. REPOSITORY LAYER (lib/data_layer/Repositories/)
/// ───────────────────────────────────────────────────
/// Files:
///   - collaborative_planning_repository.dart
///
/// Responsibilities:
///   • Single source of truth for data operations
///   • Coordinate between Services
///   • Implement UC401 & UC402 business workflows
///   • Data transformation and composition
///   • Error handling from Services
///
/// Architecture:
///   ```
///   Repository
///      ├── SupabaseService (database)
///      ├── OSMGeocodingService (location search)
///      ├── OSRMRoutingService (route calculation)
///      └── GoogleTranslateService (localization)
///   ```
///
/// Example UC401 Workflow:
///   createTravelPlan(userId, title, dates) {
///     1. Validate input
///     2. Call supabaseService.createTravelPlan(...)
///     3. Auto-create day tabs via _createDayTabs()
///     4. Return composed TravelPlan object
///   }
///
/// Example UC402 Workflow:
///   joinGroupWithCode(inviteCode, userId, ...) {
///     1. Fetch group via supabaseService.fetchGroupByInviteCode()
///     2. Add member via supabaseService.addGroupMember()
///     3. Return composed TripGroup with members
///   }
///
/// Constraints:
///   • NO UI imports (no flutter:material, no BuildContext)
///   • NO UI state management (no ChangeNotifier)
///   • Pure data layer - transformations and orchestration only
///   • Service calls organized by concern (CRUD, location, routing, etc.)
///
/// ============================================================================
/// 4. SERVICE LAYER (lib/data_layer/Service Managers/Remote Services/)
/// ───────────────────────────────────────────────────────────────────
/// Files:
///   - supabase_service.dart (Database: Supabase)
///   - osm_title_service.dart (Geocoding: OSM Nominatim)
///   - osrm_routing_service.dart (Routing: OSRM)
///   - google_translate_service.dart (Localization: Google Translate)
///
/// Responsibilities:
///   • Encapsulate external API interactions
///   • Handle HTTP requests/responses
///   • Parse API responses into domain models
///   • Implement retry logic and error handling
///   • Cache data when applicable
///
/// Each Service:
///   • Single External System (one API per service)
///   • Static initialization methods
///   • Public query/mutation methods
///   • Private API interaction methods
///   • Error logging with debugPrint()
///
/// Constraints:
///   • NO ViewModel calls
///   • NO Repository calls (services are leaf nodes)
///   • NO state management
///   • Pure API interaction + error handling
///   • Return domain models or null on failure
///
/// ============================================================================
/// 5. MODEL LAYER (lib/data_layer/Models/collaborative_models.dart)
/// ───────────────────────────────────────────────────────────────
/// Domain Models:
///   • TravelPlan - Main plan object (UC401)
///   • PlanDay - Day tabs with activities
///   • ActivityItem - Itinerary cards
///   • TripGroup - Collaborative group (UC402)
///   • TripMember - Group member with role
///   • RouteData - Route info from OSRM
///   • LocationResult - Search result from OSM
///   • TranslationResult - Translation from Google Translate
///
/// Features:
///   • toJson() / fromJson() for serialization
///   • Strongly typed fields
///   • Enums for constrained values (MemberRole, etc.)
///   • No business logic (pure data containers)
///
/// ============================================================================
/// MESSAGE COMPLIANCE
/// ============================================================================
///
/// All user-facing strings come from CollabMessages:
///
/// ✓ CORRECT:
///   notify(CollabMessages.planCreatedSuccess, Colors.green);
///   showDialog(content: Text(CollabMessages.deletePlanConfirmation(name)));
///   if (success) { /* CollabMessages.dateTabAddedSuccess */ }
///
/// ✗ WRONG:
///   notify('Plan created!', Colors.green);  // ✗ Hardcoded string
///   showDialog(content: Text('Delete [FR401_1]?'));  // ✗ Metadata in message
///   throw Exception('M1: Error');  // ✗ Tracking ID in error
///
/// ============================================================================
/// ROUTING WORKFLOW: A10 (Select View Route Map)
/// ============================================================================
///
/// Implementation Flow:
///
/// A10.1: User clicks "View Day X Route"
///   └─> day_tabs_builder.dart::_viewDayRoute()
///       └─> viewModel.calculateDayRoute()
///
/// A10.2: System retrieves coordinates from card structure [C9]
///   └─> ActivityItem has latitude, longitude fields
///       └─> activities list in PlanDay
///
/// A10.3: System sends coordinates to OSRM routing [C2] [FR401_6]
///   └─> viewModel.calculateDayRoute()
///       └─> repository.calculateDayRoute(activities)
///           └─> osrmService.calculateRoute(waypoints)
///               └─> HTTP request to OSRM API
///                   └─> Parse polyline + duration + distance
///                       └─> Return RouteData
///
/// A10.4: System displays notification banner [M26]
///   └─> notify(CollabMessages.redirectingToMapRoute(day), Colors.blue)
///       └─> Snackbar shows: "Redirecting to map to show Day X route..."
///
/// A10.5: Use case ends
///   └─> Show RouteDisplayView dialog with:
///       ├─ Distance, duration, stop count
///       ├─ Waypoint list with sequence
///       └─ "View on Map" button → Navigate to map_module_view
///
/// Code Path: day_tabs_builder.dart → route_display_view.dart → map_module_view
///
/// ============================================================================
/// FILE ORGANIZATION SUMMARY
/// ============================================================================
///
/// lib/
/// ├── core/
/// │   └── constants/
/// │       └── collab_messages.dart (Verbatim UI strings)
/// │
/// ├── data_layer/
/// │   ├── Models/
/// │   │   ├── collaborative_models.dart (TravelPlan, TripGroup, etc.)
/// │   │   └── collab_plan/
/// │   │       └── index.dart (exports)
/// │   │
/// │   ├── Repositories/
/// │   │   └── collaborative_planning_repository.dart (Orchestration)
/// │   │
/// │   └── Service Managers/Remote Services/
/// │       ├── supabase_service.dart (Database)
/// │       ├── osm_title_service.dart (Geocoding)
/// │       ├── osrm_routing_service.dart (Routing)
/// │       └── google_translate_service.dart (Localization)
/// │
/// └── ui_layer/
///     ├── ViewModel/
///     │   └── collaborative_planning_view_model.dart (State + Coordination)
///     │
///     └── View/collab_plan/
///         ├── collab_plan_main_view.dart (Entry point)
///         ├── tabs/
///         │   ├── plan_workspace_tab.dart (UC401 active plan)
///         │   ├── plan_history_tab.dart (Past plans)
///         │   ├── plan_groups_tab.dart (UC402 groups)
///         │   └── components/
///         │       ├── day_tabs_builder.dart (Day selection + routing)
///         │       ├── activity_cards_builder.dart (Cards UI)
///         │       └── empty_workspace_placeholder.dart (Empty state)
///         │
///         └── dialogs/
///             └── route_display_view.dart (A10: Route visualization)
///
/// ============================================================================
/// TESTING STRATEGIES
/// ============================================================================
///
/// Unit Tests (ViewModel):
///   - Test state transitions
///   - Test error message setting
///   - Mock repository calls
///
/// Widget Tests (Views):
///   - Test UI rendering based on state
///   - Verify ViewModel method calls
///   - Mock ViewModel behavior
///
/// Integration Tests:
///   - Full flow from View → ViewModel → Repository
///   - Verify error handling
///   - Test user workflows (UC401, UC402, A10)
///
/// ============================================================================
/// ENFORCEMENT CHECKLIST
/// ============================================================================
///
/// Before committing code:
///
/// Views (View layer):
/// ✓ No Repository imports
/// ✓ No Service imports
/// ✓ ViewModel only for data operations
/// ✓ All user messages from CollabMessages
/// ✓ All error handling via ViewModel.errorMessage
/// ✓ All async ops via ViewModel methods
///
/// ViewModel:
/// ✓ No Flutter UI imports (except ChangeNotifier)
/// ✓ Repository only (no Service calls)
/// ✓ Errors stored in state, not thrown
/// ✓ notifyListeners() after every state change
/// ✓ Private _setError(), _clearError() helpers
///
/// Repository:
/// ✓ No ViewModel imports
/// ✓ No UI imports
/// ✓ Service coordination only
/// ✓ Business logic for UC401 & UC402
/// ✓ Error handling from services
///
/// Services:
/// ✓ No ViewModel/Repository imports
/// ✓ No UI imports
/// ✓ Single external system per service
/// ✓ Static initialization
/// ✓ Leaf nodes in dependency graph
///
/// ============================================================================
