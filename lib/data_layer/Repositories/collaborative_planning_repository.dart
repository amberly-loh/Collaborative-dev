/// Collaborative Planning Repository
/// Central hub for all data operations following MVVM architecture
/// Coordinates between ViewModel, Services, and Data Layer
///
/// Responsibilities:
/// - UC401 (Manage Travel Plan): Plan CRUD, day management, activity management
/// - UC402 (Manage Trip Group): Group creation, member management, invitations
/// - Data persistence through Supabase
/// - Location search through OSM Nominatim
/// - Route calculation through OSRM
/// - Localization through Google Translate

import 'package:flutter/foundation.dart';

import '../Models/collaborative_models.dart';
import '../Service Managers/Remote Services/google_translate_service.dart';
import '../Service Managers/Remote Services/osm_title_service.dart';
import '../Service Managers/Remote Services/osrm_routing_service.dart';
import '../Service Managers/Remote Services/supabase_service.dart';

class CollaborativePlanningRepository {
  final SupabaseService _supabaseService;
  final OSMGeocodingService _osmService;
  final OSRMRoutingService _osrmService;
  final GoogleTranslateService _translateService;

  CollaborativePlanningRepository({
    required SupabaseService supabaseService,
    required OSMGeocodingService osmService,
    required OSRMRoutingService osrmService,
    required GoogleTranslateService translateService,
  })  : _supabaseService = supabaseService,
        _osmService = osmService,
        _osrmService = osrmService,
        _translateService = translateService;

  // ============================================================================
  // UC401 - MANAGE TRAVEL PLAN
  // ============================================================================

  /// Create a new travel plan
  /// Returns the created plan or null if failed
  Future<TravelPlan?> createTravelPlan({
    required String userId,
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      // Validate dates
      if (endDate.isBefore(startDate)) {
        debugPrint('End date must be after start date');
        return null;
      }

      // Create plan in Supabase
      final plan = await _supabaseService.createTravelPlan(
        userId: userId,
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
      );

      if (plan != null) {
        // Auto-create day tabs for the plan duration
        await _createDayTabs(plan.id, startDate, endDate);
      }

      return plan;
    } catch (e) {
      debugPrint('Error creating travel plan: $e');
      return null;
    }
  }

  /// Fetch all plans for a user
  Future<List<TravelPlan>> fetchUserPlans(String userId) async {
    try {
      return await _supabaseService.fetchUserPlans(userId);
    } catch (e) {
      debugPrint('Error fetching user plans: $e');
      return <TravelPlan>[];
    }
  }

  /// Fetch a specific plan with full details
  Future<TravelPlan?> fetchTravelPlan(String planId) async {
    try {
      final plan = await _supabaseService.fetchTravelPlan(planId);

      if (plan != null) {
        // Load related data
        plan.days.clear();
        plan.days.addAll(await _supabaseService.fetchPlanDays(planId));

        // Load activities for each day
        for (final day in plan.days) {
          day.activities.clear();
          day.activities
              .addAll(await _supabaseService.fetchDayActivities(day.id));
        }
      }

      return plan;
    } catch (e) {
      debugPrint('Error fetching travel plan: $e');
      return null;
    }
  }

  /// Update plan details
  Future<bool> updateTravelPlan(TravelPlan plan) async {
    try {
      return await _supabaseService.updateTravelPlan(plan);
    } catch (e) {
      debugPrint('Error updating travel plan: $e');
      return false;
    }
  }

  /// Delete a travel plan (soft delete)
  Future<bool> deleteTravelPlan(String planId) async {
    try {
      return await _supabaseService.deleteTravelPlan(planId);
    } catch (e) {
      debugPrint('Error deleting travel plan: $e');
      return false;
    }
  }

  /// Add a new day tab to plan
  Future<PlanDay?> addDayTab({
    required String planId,
    required DateTime date,
  }) async {
    try {
      final label = _generateDayLabel(date);
      return await _supabaseService.addDayTab(
        planId: planId,
        label: label,
        date: date,
      );
    } catch (e) {
      debugPrint('Error adding day tab: $e');
      return null;
    }
  }

  /// Update day tab details
  Future<bool> updateDayTab(
    String dayId, {
    required String label,
    required DateTime date,
  }) async {
    try {
      return await _supabaseService.updateDayTab(
        dayId,
        label: label,
        date: date,
      );
    } catch (e) {
      debugPrint('Error updating day tab: $e');
      return false;
    }
  }

  /// Delete a day tab
  Future<bool> deleteDayTab(String dayId) async {
    try {
      return await _supabaseService.deleteDayTab(dayId);
    } catch (e) {
      debugPrint('Error deleting day tab: $e');
      return false;
    }
  }

  /// Add an itinerary card/activity to a day
  Future<ActivityItem?> addActivity({
    required String dayId,
    required String time,
    required String title,
    required String location,
    required String category,
    required double latitude,
    required double longitude,
    String notes = '',
    String transit = '',
  }) async {
    try {
      return await _supabaseService.addActivity(
        dayId: dayId,
        time: time,
        title: title,
        location: location,
        category: category,
        latitude: latitude,
        longitude: longitude,
        notes: notes,
        transit: transit,
      );
    } catch (e) {
      debugPrint('Error adding activity: $e');
      return null;
    }
  }

  /// Update an activity
  Future<bool> updateActivity(ActivityItem activity) async {
    try {
      return await _supabaseService.updateActivity(activity);
    } catch (e) {
      debugPrint('Error updating activity: $e');
      return false;
    }
  }

  /// Delete an activity/card
  Future<bool> deleteActivity(String activityId) async {
    try {
      return await _supabaseService.deleteActivity(activityId);
    } catch (e) {
      debugPrint('Error deleting activity: $e');
      return false;
    }
  }

  /// Search for locations to add to plan
  Future<List<LocationResult>> searchLocations({
    required String query,
    int limit = 10,
  }) async {
    try {
      return await _osmService.searchLocation(
        query: query,
        limit: limit,
      );
    } catch (e) {
      debugPrint('Error searching locations: $e');
      return <LocationResult>[];
    }
  }

  /// Get location suggestions for autocomplete
  Future<List<String>> getLocationSuggestions(String partial) async {
    try {
      return await _osmService.getLocationSuggestions(partial: partial);
    } catch (e) {
      debugPrint('Error getting suggestions: $e');
      return <String>[];
    }
  }

  /// Calculate route for a day
  /// Returns route data with distance, duration, and polyline
  Future<RouteData?> calculateDayRoute({
    required List<ActivityItem> activities,
    String profile = 'car',
  }) async {
    try {
      if (activities.length < 2) {
        debugPrint('Need at least 2 activities for route calculation');
        return null;
      }

      // Convert activities to waypoints
      final waypoints = activities
          .map((activity) => RouteWaypoint(
            name: activity.title,
            latitude: activity.latitude,
            longitude: activity.longitude,
          ))
          .toList();

      // Calculate route
      final route = await _osrmService.calculateRoute(
        waypoints: waypoints,
        profile: profile,
      );

      return route;
    } catch (e) {
      debugPrint('Error calculating route: $e');
      return null;
    }
  }

  /// Optimize route order for multiple activities
  /// Useful for rearranging activities in optimal order
  Future<List<int>?> optimizeActivityOrder(List<ActivityItem> activities) async {
    try {
      if (activities.length < 2) {
        return null;
      }

      final waypoints = activities
          .map((activity) => RouteWaypoint(
            name: activity.title,
            latitude: activity.latitude,
            longitude: activity.longitude,
          ))
          .toList();

      return await _osrmService.optimizeRouteOrder(waypoints: waypoints);
    } catch (e) {
      debugPrint('Error optimizing route: $e');
      return null;
    }
  }

  /// Export plan to PDF (integration with external service)
  /// This is a placeholder - actual PDF generation would use a PDF library
  Future<bool> exportPlanToPdf(TravelPlan plan) async {
    try {
      if (plan.days.isEmpty ||
          plan.days.every((day) => day.activities.isEmpty)) {
        debugPrint('Cannot export plan with no activities');
        return false;
      }

      // PDF generation would happen here
      debugPrint('Exporting plan ${plan.title} to PDF');
      return true;
    } catch (e) {
      debugPrint('Error exporting to PDF: $e');
      return false;
    }
  }

  // ============================================================================
  // UC402 - MANAGE TRIP GROUP
  // ============================================================================

  /// Create a trip group for collaborative planning
  /// Returns the created group or null if failed
  Future<TripGroup?> createTripGroup({
    required String planId,
    required String groupName,
    required String createdBy,
  }) async {
    try {
      // Generate unique invite code
      final inviteCode = _generateInviteCode();

      final group = await _supabaseService.createTripGroup(
        planId: planId,
        name: groupName,
        inviteCode: inviteCode,
        createdBy: createdBy,
      );

      if (group != null) {
        // Add creator as admin member
        await _supabaseService.addGroupMember(
          groupId: group.id,
          userId: createdBy,
          name: 'You', // Should fetch from user profile
          email: 'user@example.com', // Should fetch from auth
          initials: 'U',
        );
      }

      return group;
    } catch (e) {
      debugPrint('Error creating trip group: $e');
      return null;
    }
  }

  /// Fetch trip group by ID
  Future<TripGroup?> fetchTripGroup(String groupId) async {
    try {
      var group = await _supabaseService.fetchTripGroup(groupId);

      if (group != null) {
        // Load members
        group.members.clear();
        group.members.addAll(
          await _supabaseService.fetchGroupMembers(groupId),
        );
      }

      return group;
    } catch (e) {
      debugPrint('Error fetching trip group: $e');
      return null;
    }
  }

  /// Join a group using invite code
  Future<TripGroup?> joinGroupWithCode({
    required String inviteCode,
    required String userId,
    required String name,
    required String email,
    required String initials,
  }) async {
    try {
      // Find group by invite code
      final group =
          await _supabaseService.fetchGroupByInviteCode(inviteCode);

      if (group == null) {
        debugPrint('Invalid invite code');
        return null;
      }

      // Add user as member
      await _supabaseService.addGroupMember(
        groupId: group.id,
        userId: userId,
        name: name,
        email: email,
        initials: initials,
      );

      // Reload group with new member
      return await fetchTripGroup(group.id);
    } catch (e) {
      debugPrint('Error joining group: $e');
      return null;
    }
  }

  /// Add a member to a group
  Future<TripMember?> addGroupMember({
    required String groupId,
    required String userId,
    required String name,
    required String email,
    required String initials,
  }) async {
    try {
      return await _supabaseService.addGroupMember(
        groupId: groupId,
        userId: userId,
        name: name,
        email: email,
        initials: initials,
      );
    } catch (e) {
      debugPrint('Error adding group member: $e');
      return null;
    }
  }

  /// Fetch all members of a group
  Future<List<TripMember>> fetchGroupMembers(String groupId) async {
    try {
      return await _supabaseService.fetchGroupMembers(groupId);
    } catch (e) {
      debugPrint('Error fetching group members: $e');
      return <TripMember>[];
    }
  }

  /// Remove a member from group
  Future<bool> removeGroupMember(String memberId) async {
    try {
      return await _supabaseService.removeGroupMember(memberId);
    } catch (e) {
      debugPrint('Error removing member: $e');
      return false;
    }
  }

  /// Update member role (promote to admin, demote to member)
  Future<bool> updateMemberRole(
    String memberId,
    MemberRole newRole,
  ) async {
    try {
      return await _supabaseService.updateMemberRole(memberId, newRole);
    } catch (e) {
      debugPrint('Error updating member role: $e');
      return false;
    }
  }

  /// Leave a group as current user
  Future<bool> leaveGroup({
    required String groupId,
    required String userId,
  }) async {
    try {
      final members = await fetchGroupMembers(groupId);
      final currentMember =
          members.firstWhere((m) => m.userId == userId, orElse: () => null as dynamic);

      // Check if user is admin
      if (currentMember.role == MemberRole.admin) {
        // Check if there are other admins
        final otherAdmins = members.where((m) => m.role == MemberRole.admin).length > 1;
        if (!otherAdmins) {
          debugPrint('Must transfer admin rights before leaving');
          return false;
        }
      }

      return await removeGroupMember(currentMember.id);
    } catch (e) {
      debugPrint('Error leaving group: $e');
      return false;
    }
  }

  /// Save a heritage place to group's saved places
  Future<bool> savePlaceToGroup({
    required String groupId,
    required String placeId,
    required String placeName,
  }) async {
    try {
      return await _supabaseService.savePlaceToGroup(
        groupId: groupId,
        placeId: placeId,
        placeName: placeName,
      );
    } catch (e) {
      debugPrint('Error saving place to group: $e');
      return false;
    }
  }

  /// Fetch saved places for a group
  Future<List<String>> fetchGroupSavedPlaces(String groupId) async {
    try {
      return await _supabaseService.fetchGroupSavedPlaces(groupId);
    } catch (e) {
      debugPrint('Error fetching saved places: $e');
      return <String>[];
    }
  }

  // ============================================================================
  // LOCALIZATION & TRANSLATION
  // ============================================================================

  /// Translate text to selected language
  /// Automatically handles caching
  Future<String?> translateText({
    required String text,
    required TranslationLanguage language,
  }) async {
    try {
      final result = await _translateService.translate(
        text: text,
        targetLanguage: language,
      );
      return result?.translatedText;
    } catch (e) {
      debugPrint('Error translating text: $e');
      return text; // Return original text if translation fails
    }
  }

  /// Translate place information for collaborative planning
  Future<Map<String, String>?> translatePlace({
    required String placeName,
    required String placeDescription,
    required TranslationLanguage language,
  }) async {
    try {
      return await _translateService.translatePlace(
        placeName: placeName,
        placeDescription: placeDescription,
        targetLanguage: language,
      );
    } catch (e) {
      debugPrint('Error translating place: $e');
      return null;
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Generate day label (e.g., "Day 1", "Day 2")
  String _generateDayLabel(DateTime date) {
    // Format: "Day 1 (Jan 15)"
    final dayOfMonth = date.day;
    final monthName = _monthName(date.month);
    return 'Day $dayOfMonth ($monthName ${date.day})';
  }

  /// Get month name abbreviation
  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  /// Generate random invite code for group
  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = <String>[];
    for (int i = 0; i < 6; i++) {
      random.add(chars[DateTime.now().microsecond % chars.length]);
    }
    return random.join();
  }

  /// Auto-create day tabs for plan duration
  Future<void> _createDayTabs(
    String planId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final duration = endDate.difference(startDate).inDays + 1;
      for (int i = 0; i < duration; i++) {
        final date = startDate.add(Duration(days: i));
        await addDayTab(planId: planId, date: date);
      }
    } catch (e) {
      debugPrint('Error creating day tabs: $e');
    }
  }
}
