import 'package:flutter/foundation.dart';

import '../../core/constants/collab_messages.dart';
import '../../data_layer/Models/app_models.dart' show HeritagePlace, Traveller;
import '../../data_layer/Models/collaborative_models.dart' hide HeritagePlace;
import '../../data_layer/Repositories/collaborative_planning_repository.dart';
import '../../data_layer/Service Managers/Remote Services/google_translate_service.dart';
import '../../data_layer/Service Managers/Remote Services/osm_title_service.dart';
import '../../data_layer/Service Managers/Remote Services/osrm_routing_service.dart';
import '../../data_layer/Service Managers/Remote Services/supabase_service.dart';

enum PlanSection { workspace, history, groups }

/// ViewModel for Collaborative Planning Module (UC401 & UC402)
/// Implements MVVM architecture pattern
/// Manages state and coordinates with repository layer
class CollaborativePlanningViewModel extends ChangeNotifier {
  final CollaborativePlanningRepository _repository;

  // Current user info (would be injected from auth service)
  late String _currentUserId;
  late String _currentUserName;
  late String _currentUserEmail;

  // Plan state
  TravelPlan? _currentPlan;
  List<TravelPlan> _userPlans = <TravelPlan>[];
  List<String> _planHistory = <String>[];

  // Group state
  TripGroup? _currentGroup;
  List<TripMember> _groupMembers = <TripMember>[];

  // UI state
  PlanSection _section = PlanSection.workspace;
  int _dayIndex = 0;
  bool _isLoading = false;
  bool _isExporting = false;
  String? _errorMessage;

  // Demo group-member state (used by the plan module UI)
  final List<Traveller> _travellers = <Traveller>[
    Traveller(name: 'Amberly', initials: 'AM', role: 'Admin'),
    Traveller(name: 'Li Ting', initials: 'LT', role: 'Member'),
  ];

  // Location search state
  List<LocationResult> _locationSearchResults = <LocationResult>[];
  bool _isSearching = false;

  CollaborativePlanningViewModel({
    CollaborativePlanningRepository? repository,
    String currentUserId = 'demo-user',
    String currentUserName = 'Amberly',
    String currentUserEmail = 'amberly@example.com',
  })  : _repository = repository ??
            CollaborativePlanningRepository(
              supabaseService: SupabaseService(),
              osmService: OSMGeocodingService(),
              osrmService: OSRMRoutingService(),
              translateService: GoogleTranslateService(),
            ),
        _currentUserId = currentUserId,
        _currentUserName = currentUserName,
        _currentUserEmail = currentUserEmail {
    _initialize();
  }

  // ============================================================================
  // GETTERS
  // ============================================================================

  List<PlanDay> get days =>
      _currentPlan?.days ?? List<PlanDay>.unmodifiable(<PlanDay>[]);
  List<TravelPlan> get userPlans => List<TravelPlan>.unmodifiable(_userPlans);
  List<String> get planHistory => List<String>.unmodifiable(_planHistory);
  List<TripMember> get groupMembers =>
      List<TripMember>.unmodifiable(_groupMembers);
  List<LocationResult> get locationResults =>
      List<LocationResult>.unmodifiable(_locationSearchResults);

  PlanSection get section => _section;
  int get dayIndex => _dayIndex.clamp(0, days.length - 1);
  PlanDay? get activeDay => days.isNotEmpty ? days[dayIndex] : null;
  TravelPlan? get currentPlan => _currentPlan;
  TripGroup? get currentGroup => _currentGroup;
  bool get isLoading => _isLoading;
  bool get isExporting => _isExporting;
  bool get isSearching => _isSearching;
  String? get errorMessage => _errorMessage;

  bool get hasConflict {
    if (activeDay == null) return false;
    final times = <String>{};
    for (final a in activeDay!.activities) {
      if (!times.add(a.time)) return true;
    }
    return false;
  }

  bool get hasActivities =>
      _currentPlan != null &&
      _currentPlan!.days.isNotEmpty &&
      _currentPlan!.days.any((day) => day.activities.isNotEmpty);

  // ============================================================================
  // INITIALIZATION
  // ============================================================================

  Future<void> _initialize() async {
    _setLoading(true);
    try {
      await loadUserPlans();
    } catch (e) {
      _setError('Failed to initialize: $e');
    } finally {
      _setLoading(false);
    }
    // Demo fallback so the plan module is usable without a backend session.
    if (_currentPlan == null) {
      _loadDemoPlan();
    }
  }

  void _loadDemoPlan() {
    final start = DateTime(2026, 8, 20);
    final demoDays = List<PlanDay>.generate(3, (int i) {
      final date = start.add(Duration(days: i));
      final activities = i == 0
          ? <ActivityItem>[
              ActivityItem(
                id: 'demo-a1',
                dayId: 'demo-day-$i',
                time: '09:00 AM',
                title: 'Sultan Abdul Samad Building',
                location: 'Jalan Raja, Dataran Merdeka, KL',
                category: 'Heritage',
                latitude: 3.1478,
                longitude: 101.6935,
                notes: 'Moorish-style landmark built in 1897.',
              ),
              ActivityItem(
                id: 'demo-a2',
                dayId: 'demo-day-$i',
                time: '01:00 PM',
                title: 'Petaling Street lunch',
                location: 'Chinatown, Kuala Lumpur',
                category: 'Food',
                latitude: 3.1436,
                longitude: 101.6968,
              ),
            ]
          : <ActivityItem>[];
      return PlanDay(
        id: 'demo-day-$i',
        planId: 'demo-plan',
        label: 'Day ${i + 1}',
        date: date,
        activities: activities,
      );
    });
    final demoPlan = TravelPlan(
      id: 'demo-plan',
      userId: _currentUserId,
      title: 'Penang Food & Heritage',
      description: 'Penang & Kuala Lumpur · Malaysia',
      startDate: start,
      endDate: start.add(const Duration(days: 2)),
      days: demoDays,
    );
    _currentPlan = demoPlan;
    if (_userPlans.isEmpty) {
      _userPlans = <TravelPlan>[demoPlan];
      _planHistory = <String>[demoPlan.title];
    }
    _dayIndex = 0;
    notifyListeners();
  }

  // ============================================================================
  // PLAN OPERATIONS (UC401)
  // ============================================================================

  Future<void> loadUserPlans() async {
    _setLoading(true);
    try {
      _userPlans =
          await _repository.fetchUserPlans(_currentUserId);
      _planHistory = _userPlans.map((p) => p.title).toList();
      _clearError();
    } catch (e) {
      _setError('Failed to load plans: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> createNewPlan({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    _setLoading(true);
    try {
      final plan = await _repository.createTravelPlan(
        userId: _currentUserId,
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
      );

      if (plan != null) {
        _currentPlan = plan;
        _userPlans.insert(0, plan);
        _planHistory.insert(0, title);
        _section = PlanSection.workspace;
        _dayIndex = 0;
        _clearError();
        notifyListeners();
        return true;
      } else {
        _setError(CollabMessages.planCreatedSuccess);
        return false;
      }
    } catch (e) {
      _setError('Failed to create plan: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> openPlan(TravelPlan plan) async {
    _setLoading(true);
    try {
      final fullPlan = await _repository.fetchTravelPlan(plan.id);
      if (fullPlan != null) {
        _currentPlan = fullPlan;
        _section = PlanSection.workspace;
        _dayIndex = 0;
        _clearError();
      } else {
        _setError('Failed to load plan');
      }
    } catch (e) {
      _setError('Error opening plan: $e');
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<bool> deletePlan(String planId) async {
    _setLoading(true);
    try {
      final success = await _repository.deleteTravelPlan(planId);
      if (success) {
        _userPlans.removeWhere((p) => p.id == planId);
        if (_currentPlan?.id == planId) {
          _currentPlan = null;
        }
        _clearError();
        notifyListeners();
      } else {
        _setError(CollabMessages.planDeletedSuccess);
      }
      return success;
    } catch (e) {
      _setError('Failed to delete plan: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updatePlanDetails({
    required String title,
    required String description,
  }) async {
    if (_currentPlan == null) return false;

    _setLoading(true);
    try {
      _currentPlan!.title = title;
      _currentPlan!.description = description;

      final success = await _repository.updateTravelPlan(_currentPlan!);
      if (success) {
        _clearError();
        notifyListeners();
      } else {
        _setError('Failed to update plan');
      }
      return success;
    } catch (e) {
      _setError('Error updating plan: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ============================================================================
  // DAY TAB OPERATIONS
  // ============================================================================

  Future<bool> addDayTab(DateTime date) async {
    if (_currentPlan == null) return false;

    _setLoading(true);
    try {
      final dayTab = await _repository.addDayTab(
        planId: _currentPlan!.id,
        date: date,
      );

      if (dayTab != null) {
        _currentPlan!.days.add(dayTab);
        _currentPlan!.days.sort((a, b) => a.date.compareTo(b.date));
        _clearError();
        notifyListeners();
        return true;
      } else {
        _setError(CollabMessages.dateTabAddedSuccess);
        return false;
      }
    } catch (e) {
      _setError('Failed to add day: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateDayTab(
    PlanDay day, {
    required String label,
    required DateTime date,
  }) async {
    _setLoading(true);
    try {
      final success = await _repository.updateDayTab(
        day.id,
        label: label,
        date: date,
      );

      if (success) {
        day.label = label;
        day.date = date;
        if (_currentPlan != null) {
          _currentPlan!.days.sort((a, b) => a.date.compareTo(b.date));
        }
        _clearError();
        notifyListeners();
      } else {
        _setError(CollabMessages.dateTabUpdatedSuccess);
      }
      return success;
    } catch (e) {
      _setError('Failed to update day: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deleteDayTab(PlanDay day) async {
    if (_currentPlan == null || _currentPlan!.days.length <= 1) {
      _setError('Cannot delete the last day');
      return false;
    }

    _setLoading(true);
    try {
      final success = await _repository.deleteDayTab(day.id);
      if (success) {
        _currentPlan!.days.remove(day);
        _dayIndex = _dayIndex.clamp(0, _currentPlan!.days.length - 1);
        _clearError();
        notifyListeners();
      } else {
        _setError(CollabMessages.dateTabRemovedSuccess);
      }
      return success;
    } catch (e) {
      _setError('Failed to delete day: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ============================================================================
  // ACTIVITY/CARD OPERATIONS
  // ============================================================================

  /// Add an activity card (UI-facing): takes a ready-built [ActivityItem].
  Future<bool> addActivity(ActivityItem item) async {
    if (activeDay == null) return false;

    _setLoading(true);
    try {
      final activity = await _repository.addActivity(
        dayId: activeDay!.id,
        time: item.time,
        title: item.title,
        location: item.location,
        category: item.category,
        latitude: item.latitude,
        longitude: item.longitude,
        notes: item.notes,
        transit: item.transit,
      );

      if (activity != null) {
        activeDay!.activities.add(activity);
      } else {
        // Offline/demo mode: keep the card locally so the UI stays responsive.
        activeDay!.activities.add(item);
      }
      _clearError();
      notifyListeners();
      return true;
    } catch (e) {
      activeDay!.activities.add(item);
      _setError('Failed to add activity: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateActivity(
    ActivityItem activity, {
    String? time,
    String? title,
    String? location,
    String? notes,
  }) async {
    _setLoading(true);
    try {
      if (time != null) activity.time = time;
      if (title != null) activity.title = title;
      if (location != null) activity.location = location;
      if (notes != null) activity.notes = notes;

      final success = await _repository.updateActivity(activity);
      if (success) {
        _clearError();
        notifyListeners();
      } else {
        _setError('Failed to update activity');
      }
      return success;
    } catch (e) {
      _setError('Error updating activity: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> deleteActivity(ActivityItem activity) async {
    _setLoading(true);
    try {
      final success = await _repository.deleteActivity(activity.id);
      if (success) {
        activeDay?.activities.remove(activity);
        _clearError();
        notifyListeners();
      } else {
        _setError(CollabMessages.cardRemovedSuccess);
      }
      return success;
    } catch (e) {
      _setError('Failed to delete activity: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void reorderActivities(int oldIndex, int newIndex) {
    if (activeDay == null) return;

    if (newIndex > oldIndex) newIndex--;
    final item = activeDay!.activities.removeAt(oldIndex);
    activeDay!.activities.insert(newIndex, item);
    notifyListeners();
  }

  // ============================================================================
  // LOCATION SEARCH & ROUTE OPERATIONS
  // ============================================================================

  Future<void> searchLocations(String query) async {
    if (query.isEmpty) {
      _locationSearchResults = <LocationResult>[];
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    try {
      _locationSearchResults =
          await _repository.searchLocations(query: query, limit: 10);
      _clearError();
    } catch (e) {
      _setError('Search failed: $e');
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<void> addLocationToActivity(LocationResult location) async {
    if (activeDay == null) return;

    final success = await addActivity(
      ActivityItem(
        id: 'loc-${DateTime.now().millisecondsSinceEpoch}',
        dayId: activeDay!.id,
        time: '03:00 PM',
        title: location.name,
        location: location.displayName,
        category: 'Place',
        latitude: location.latitude,
        longitude: location.longitude,
        notes: location.address,
      ),
    );

    if (success) {
      _locationSearchResults = <LocationResult>[];
      notifyListeners();
    }
  }

  Future<RouteData?> calculateDayRoute() async {
    if (activeDay == null || activeDay!.activities.length < 2) {
      _setError('Need at least 2 activities for route calculation');
      return null;
    }

    _setLoading(true);
    try {
      final route =
          await _repository.calculateDayRoute(activities: activeDay!.activities);
      _clearError();
      return route;
    } catch (e) {
      _setError('Failed to calculate route: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> optimizeActivityOrder() async {
    if (activeDay == null || activeDay!.activities.length < 2) {
      return false;
    }

    _setLoading(true);
    try {
      final optimizedOrder = await _repository
          .optimizeActivityOrder(activeDay!.activities);

      if (optimizedOrder != null) {
        final optimized = <ActivityItem>[];
        for (final index in optimizedOrder) {
          if (index < activeDay!.activities.length) {
            optimized.add(activeDay!.activities[index]);
          }
        }
        activeDay!.activities.clear();
        activeDay!.activities.addAll(optimized);
        _clearError();
        notifyListeners();
        return true;
      } else {
        _setError('Failed to optimize route');
        return false;
      }
    } catch (e) {
      _setError('Error optimizing route: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ============================================================================
  // EXPORT OPERATIONS
  // ============================================================================

  Future<bool> exportPlanToPdf() async {
    if (_currentPlan == null || !hasActivities) {
      _setError(CollabMessages.exportNeedOneCard);
      return false;
    }

    _isExporting = true;
    notifyListeners();

    try {
      final success =
          await _repository.exportPlanToPdf(_currentPlan!);
      if (success) {
        _clearError();
      } else {
        _setError(CollabMessages.exportErrorRetry);
      }
      return success;
    } catch (e) {
      _setError('Export failed: $e');
      return false;
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  // ============================================================================
  // GROUP OPERATIONS (UC402)
  // ============================================================================

  Future<bool> createTripGroup({
    required String groupName,
  }) async {
    if (_currentPlan == null) return false;

    _setLoading(true);
    try {
      final group = await _repository.createTripGroup(
        planId: _currentPlan!.id,
        groupName: groupName,
        createdBy: _currentUserId,
      );

      if (group != null) {
        _currentGroup = group;
        await loadGroupMembers(group.id);
        _clearError();
        notifyListeners();
        return true;
      } else {
        _setError('Failed to create group');
        return false;
      }
    } catch (e) {
      _setError('Error creating group: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> joinGroupWithCode(String inviteCode) async {
    _setLoading(true);
    try {
      final group = await _repository.joinGroupWithCode(
        inviteCode: inviteCode,
        userId: _currentUserId,
        name: _currentUserName,
        email: _currentUserEmail,
        initials: _currentUserName
            .split(' ')
            .map((word) => word.isNotEmpty ? word[0] : '')
            .join()
            .toUpperCase(),
      );

      if (group != null) {
        _currentGroup = group;
        await loadGroupMembers(group.id);
        _clearError();
        notifyListeners();
        return true;
      } else {
        _setError(CollabMessages.invalidCode);
        return false;
      }
    } catch (e) {
      _setError('Failed to join group: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadGroupMembers(String groupId) async {
    try {
      _groupMembers = await _repository.fetchGroupMembers(groupId);
      _clearError();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load members: $e');
    }
  }

  Future<bool> removeGroupMember(TripMember member) async {
    _setLoading(true);
    try {
      final success = await _repository.removeGroupMember(member.id);
      if (success) {
        _groupMembers.remove(member);
        _clearError();
        notifyListeners();
      } else {
        _setError(CollabMessages.confirmRemoveMember);
      }
      return success;
    } catch (e) {
      _setError('Error removing member: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateMemberRole(
    TripMember member,
    MemberRole newRole,
  ) async {
    _setLoading(true);
    try {
      final success =
          await _repository.updateMemberRole(member.id, newRole);
      if (success) {
        member.role = newRole;
        _clearError();
        notifyListeners();
      } else {
        _setError('Failed to update member role');
      }
      return success;
    } catch (e) {
      _setError('Error updating role: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> leaveGroup() async {
    if (_currentGroup == null) return false;

    _setLoading(true);
    try {
      final success = await _repository.leaveGroup(
        groupId: _currentGroup!.id,
        userId: _currentUserId,
      );

      if (success) {
        _currentGroup = null;
        _groupMembers = <TripMember>[];
        _clearError();
        notifyListeners();
      } else {
        _setError(CollabMessages.adminTransferWarning);
      }
      return success;
    } catch (e) {
      _setError('Error leaving group: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ============================================================================
  // COMPATIBILITY API (used by plan_module_view.dart)
  // ============================================================================

  /// Names of saved plans, shown in the history tab.
  List<String> get history => planHistory;

  /// Display name of the current plan.
  String get planName => _currentPlan?.title ?? 'Penang Food & Heritage';

  /// Group members shown in the travellers tab.
  List<Traveller> get travellers =>
      List<Traveller>.unmodifiable(_travellers);

  /// Alias of [reorderActivities] used as a tear-off in the UI.
  void reorder(int oldIndex, int newIndex) =>
      reorderActivities(oldIndex, newIndex);

  /// Whether a PDF export is currently running.
  bool get exporting => _isExporting;

  /// Demo PDF export (delegates to [exportPlanToPdf]).
  Future<void> exportPdfDemo() async {
    await exportPlanToPdf();
  }

  /// Add a saved heritage place to the active day as an activity card.
  Future<void> addPlace(HeritagePlace place) async {
    if (activeDay == null) return;
    await addActivity(
      ActivityItem(
        id: 'p-${place.id}-${DateTime.now().millisecondsSinceEpoch}',
        dayId: activeDay!.id,
        time: '12:00 PM',
        title: place.name,
        location: place.address,
        category: place.category,
        latitude: place.latitude,
        longitude: place.longitude,
        notes: place.shortDescription,
      ),
    );
  }

  /// Create a plan with [days] day tabs starting at [start].
  Future<bool> createPlan(String name, DateTime start, int days) async {
    return createNewPlan(
      title: name,
      description: '',
      startDate: start,
      endDate: start.add(Duration(days: days - 1)),
    );
  }

  /// Rename/move a day tab to a new [date] (keeps its label).
  Future<bool> renameDay(PlanDay day, DateTime date) async {
    return updateDayTab(day, label: day.label, date: date);
  }

  /// Delete a day tab.
  Future<bool> deleteDay(PlanDay day) => deleteDayTab(day);

  /// Add a new day tab.
  Future<bool> addDay(DateTime date) => addDayTab(date);

  /// Move the second card of every clashing time pair 15 minutes later.
  void autoFixConflict() {
    if (activeDay == null) return;
    final activities = activeDay!.activities;
    final seen = <String>{};
    for (final a in activities) {
      if (!seen.add(a.time)) {
        final match = RegExp(r'^(\d{1,2}):(\d{2}) (AM|PM)$').firstMatch(a.time);
        if (match != null) {
          var hour = int.parse(match.group(1)!);
          var minute = int.parse(match.group(2)!) + 15;
          final period = match.group(3)!;
          var newPeriod = period;
          if (minute >= 60) {
            minute -= 60;
            hour += 1;
            if (hour > 12) {
              hour -= 12;
              newPeriod = period == 'AM' ? 'PM' : 'AM';
            }
          }
          a.time =
              '$hour:${minute.toString().padLeft(2, '0')} $newPeriod';
        }
      }
    }
    notifyListeners();
  }

  /// Open a saved plan from history by name.
  Future<void> openHistoryPlan(String name) async {
    final match = _userPlans.where((p) => p.title == name).toList();
    if (match.isNotEmpty) {
      await openPlan(match.first);
    } else {
      _setError("Plan '$name' is not available in this demo session.");
      notifyListeners();
    }
  }

  /// Toggle a traveller between Admin and Member.
  void updateRole(Traveller traveller) {
    traveller.role = traveller.role == 'Admin' ? 'Member' : 'Admin';
    notifyListeners();
  }

  /// Remove a traveller from the group.
  void removeTraveller(Traveller traveller) {
    _travellers.remove(traveller);
    notifyListeners();
  }

  // ============================================================================
  // UI STATE MANAGEMENT
  // ============================================================================

  void setSection(PlanSection value) {
    _section = value;
    notifyListeners();
  }

  void setDay(int index) {
    _dayIndex = index.clamp(0, days.length - 1);
    notifyListeners();
  }

  void clearSearch() {
    _locationSearchResults = <LocationResult>[];
    notifyListeners();
  }

  void clearError() {
    _clearError();
  }

  void reset() {
    _currentPlan = null;
    _currentGroup = null;
    _groupMembers = <TripMember>[];
    _locationSearchResults = <LocationResult>[];
    _section = PlanSection.workspace;
    _dayIndex = 0;
    _errorMessage = null;
    notifyListeners();
  }

  // ============================================================================
  // PRIVATE HELPER METHODS
  // ============================================================================

  void _setLoading(bool value) {
    _isLoading = value;
  }

  void _setError(String message) {
    _errorMessage = message;
    debugPrint('ViewModel Error: $message');
  }

  void _clearError() {
    _errorMessage = null;
  }
}
