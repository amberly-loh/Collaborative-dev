/// Supabase Service for Collaborative Planning Backend
/// Handles all data persistence and real-time operations for UC401 & UC402
///
/// Required dependencies in pubspec.yaml:
/// - supabase_flutter: ^2.0.0
/// - supabase: ^2.0.0

import 'package:flutter/foundation.dart';

import '../../Models/collaborative_models.dart';

class SupabaseService {
  /// The Supabase client, injected via [setClient]. Kept as `dynamic`
  /// so this file compiles without hard supabase client typing.
  static dynamic _supabaseClient;

  /// Initialize with Supabase client
  /// Call this during app startup
  static Future<void> initialize({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) async {
    // Implementation would use supabase_flutter package
    // For now, interface is defined
    debugPrint('SupabaseService initialized');
  }

  /// Create a new travel plan (UC401)
  Future<TravelPlan?> createTravelPlan({
    required String userId,
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final response = await _supabaseClient
          .from('travel_plans')
          .insert(<String, dynamic>{
        'user_id': userId,
        'title': title,
        'description': description,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'is_archived': false,
      }).select();

      if (response.isNotEmpty) {
        final json = response.first as Map<String, dynamic>;
        return TravelPlan.fromJson(json);
      }
    } catch (e) {
      debugPrint('Error creating travel plan: $e');
    }
    return null;
  }

  /// Fetch all travel plans for a user
  Future<List<TravelPlan>> fetchUserPlans(String userId) async {
    try {
      final response = await _supabaseClient
          .from('travel_plans')
          .select()
          .eq('user_id', userId)
          .eq('is_archived', false)
          .order('created_at', ascending: false);

      return (response as List)
          .cast<Map<String, dynamic>>()
          .map((json) => TravelPlan.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching user plans: $e');
      return <TravelPlan>[];
    }
  }

  /// Fetch a specific travel plan with all related data
  Future<TravelPlan?> fetchTravelPlan(String planId) async {
    try {
      final response = await _supabaseClient
          .from('travel_plans')
          .select()
          .eq('id', planId)
          .single();

      return TravelPlan.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error fetching travel plan: $e');
    }
    return null;
  }

  /// Update a travel plan
  Future<bool> updateTravelPlan(TravelPlan plan) async {
    try {
      await _supabaseClient
          .from('travel_plans')
          .update(plan.toJson())
          .eq('id', plan.id);
      return true;
    } catch (e) {
      debugPrint('Error updating travel plan: $e');
      return false;
    }
  }

  /// Delete a travel plan (soft delete - archive)
  Future<bool> deleteTravelPlan(String planId) async {
    try {
      await _supabaseClient
          .from('travel_plans')
          .update(<String, dynamic>{'is_archived': true})
          .eq('id', planId);
      return true;
    } catch (e) {
      debugPrint('Error deleting travel plan: $e');
      return false;
    }
  }

  /// Add a day tab to a plan
  Future<PlanDay?> addDayTab({
    required String planId,
    required String label,
    required DateTime date,
  }) async {
    try {
      final response = await _supabaseClient
          .from('plan_days')
          .insert(<String, dynamic>{
        'plan_id': planId,
        'label': label,
        'date': date.toIso8601String(),
      }).select();

      if (response.isNotEmpty) {
        final json = response.first as Map<String, dynamic>;
        return PlanDay(
          id: json['id'] as String,
          planId: json['plan_id'] as String,
          label: json['label'] as String,
          date: DateTime.parse(json['date'] as String),
          activities: <ActivityItem>[],
        );
      }
    } catch (e) {
      debugPrint('Error adding day tab: $e');
    }
    return null;
  }

  /// Fetch all days for a plan
  Future<List<PlanDay>> fetchPlanDays(String planId) async {
    try {
      final response = await _supabaseClient
          .from('plan_days')
          .select()
          .eq('plan_id', planId)
          .order('date', ascending: true);

      return (response as List)
          .cast<Map<String, dynamic>>()
          .map((json) => PlanDay(
            id: json['id'] as String,
            planId: json['plan_id'] as String,
            label: json['label'] as String,
            date: DateTime.parse(json['date'] as String),
            activities: <ActivityItem>[],
          ))
          .toList();
    } catch (e) {
      debugPrint('Error fetching plan days: $e');
      return <PlanDay>[];
    }
  }

  /// Update a day tab
  Future<bool> updateDayTab(
    String dayId, {
    required String label,
    required DateTime date,
  }) async {
    try {
      await _supabaseClient
          .from('plan_days')
          .update(<String, dynamic>{
        'label': label,
        'date': date.toIso8601String(),
      }).eq('id', dayId);
      return true;
    } catch (e) {
      debugPrint('Error updating day tab: $e');
      return false;
    }
  }

  /// Delete a day tab
  Future<bool> deleteDayTab(String dayId) async {
    try {
      await _supabaseClient.from('plan_days').delete().eq('id', dayId);
      return true;
    } catch (e) {
      debugPrint('Error deleting day tab: $e');
      return false;
    }
  }

  /// Add an activity/card to a day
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
      final response = await _supabaseClient
          .from('activities')
          .insert(<String, dynamic>{
        'day_id': dayId,
        'time': time,
        'title': title,
        'location': location,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'notes': notes,
        'transit': transit,
      }).select();

      if (response.isNotEmpty) {
        final json = response.first as Map<String, dynamic>;
        return ActivityItem(
          id: json['id'] as String,
          dayId: json['day_id'] as String,
          time: json['time'] as String,
          title: json['title'] as String,
          location: json['location'] as String,
          category: json['category'] as String,
          latitude: (json['latitude'] as num).toDouble(),
          longitude: (json['longitude'] as num).toDouble(),
          notes: json['notes'] as String? ?? '',
          transit: json['transit'] as String? ?? '',
        );
      }
    } catch (e) {
      debugPrint('Error adding activity: $e');
    }
    return null;
  }

  /// Fetch all activities for a day
  Future<List<ActivityItem>> fetchDayActivities(String dayId) async {
    try {
      final response = await _supabaseClient
          .from('activities')
          .select()
          .eq('day_id', dayId)
          .order('time', ascending: true);

      return (response as List)
          .cast<Map<String, dynamic>>()
          .map((json) => ActivityItem(
            id: json['id'] as String,
            dayId: json['day_id'] as String,
            time: json['time'] as String,
            title: json['title'] as String,
            location: json['location'] as String,
            category: json['category'] as String,
            latitude: (json['latitude'] as num).toDouble(),
            longitude: (json['longitude'] as num).toDouble(),
            notes: json['notes'] as String? ?? '',
            transit: json['transit'] as String? ?? '',
          ))
          .toList();
    } catch (e) {
      debugPrint('Error fetching day activities: $e');
      return <ActivityItem>[];
    }
  }

  /// Update an activity
  Future<bool> updateActivity(ActivityItem activity) async {
    try {
      await _supabaseClient.from('activities').update(<String, dynamic>{
        'time': activity.time,
        'title': activity.title,
        'location': activity.location,
        'category': activity.category,
        'latitude': activity.latitude,
        'longitude': activity.longitude,
        'notes': activity.notes,
        'transit': activity.transit,
      }).eq('id', activity.id);
      return true;
    } catch (e) {
      debugPrint('Error updating activity: $e');
      return false;
    }
  }

  /// Delete an activity/card
  Future<bool> deleteActivity(String activityId) async {
    try {
      await _supabaseClient.from('activities').delete().eq('id', activityId);
      return true;
    } catch (e) {
      debugPrint('Error deleting activity: $e');
      return false;
    }
  }

  /// Create a trip group (UC402)
  Future<TripGroup?> createTripGroup({
    required String planId,
    required String name,
    required String inviteCode,
    required String createdBy,
  }) async {
    try {
      final response = await _supabaseClient
          .from('trip_groups')
          .insert(<String, dynamic>{
        'plan_id': planId,
        'name': name,
        'invite_code': inviteCode,
        'created_by': createdBy,
      }).select();

      if (response.isNotEmpty) {
        final json = response.first as Map<String, dynamic>;
        return TripGroup.fromJson(json);
      }
    } catch (e) {
      debugPrint('Error creating trip group: $e');
    }
    return null;
  }

  /// Fetch a trip group by ID
  Future<TripGroup?> fetchTripGroup(String groupId) async {
    try {
      final response = await _supabaseClient
          .from('trip_groups')
          .select()
          .eq('id', groupId)
          .single();

      return TripGroup.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error fetching trip group: $e');
    }
    return null;
  }

  /// Fetch group by invite code
  Future<TripGroup?> fetchGroupByInviteCode(String inviteCode) async {
    try {
      final response = await _supabaseClient
          .from('trip_groups')
          .select()
          .eq('invite_code', inviteCode)
          .single();

      return TripGroup.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error fetching group by invite code: $e');
    }
    return null;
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
      final response = await _supabaseClient
          .from('group_members')
          .insert(<String, dynamic>{
        'group_id': groupId,
        'user_id': userId,
        'name': name,
        'email': email,
        'initials': initials,
        'role': 'member',
      }).select();

      if (response.isNotEmpty) {
        return TripMember.fromJson(response.first as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('Error adding group member: $e');
    }
    return null;
  }

  /// Fetch all members of a group
  Future<List<TripMember>> fetchGroupMembers(String groupId) async {
    try {
      final response = await _supabaseClient
          .from('group_members')
          .select()
          .eq('group_id', groupId);

      return (response as List)
          .cast<Map<String, dynamic>>()
          .map((json) => TripMember.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('Error fetching group members: $e');
      return <TripMember>[];
    }
  }

  /// Remove a member from group
  Future<bool> removeGroupMember(String memberId) async {
    try {
      await _supabaseClient
          .from('group_members')
          .delete()
          .eq('id', memberId);
      return true;
    } catch (e) {
      debugPrint('Error removing group member: $e');
      return false;
    }
  }

  /// Update member role (admin/member)
  Future<bool> updateMemberRole(
    String memberId,
    MemberRole newRole,
  ) async {
    try {
      await _supabaseClient
          .from('group_members')
          .update(<String, dynamic>{'role': newRole.name})
          .eq('id', memberId);
      return true;
    } catch (e) {
      debugPrint('Error updating member role: $e');
      return false;
    }
  }

  /// Update member online status
  Future<bool> updateMemberOnlineStatus(
    String memberId,
    bool isOnline,
  ) async {
    try {
      await _supabaseClient
          .from('group_members')
          .update(<String, dynamic>{'is_online': isOnline})
          .eq('id', memberId);
      return true;
    } catch (e) {
      debugPrint('Error updating member status: $e');
      return false;
    }
  }

  /// Save a heritage place to plan
  Future<bool> savePlaceToGroup({
    required String groupId,
    required String placeId,
    required String placeName,
  }) async {
    try {
      await _supabaseClient.from('saved_places').insert(<String, dynamic>{
        'group_id': groupId,
        'place_id': placeId,
        'place_name': placeName,
      });
      return true;
    } catch (e) {
      debugPrint('Error saving place to group: $e');
      return false;
    }
  }

  /// Fetch saved places for a group
  Future<List<String>> fetchGroupSavedPlaces(String groupId) async {
    try {
      final response = await _supabaseClient
          .from('saved_places')
          .select('place_id, place_name')
          .eq('group_id', groupId);

      return (response as List)
          .map((item) => item['place_name'] as String)
          .toList();
    } catch (e) {
      debugPrint('Error fetching saved places: $e');
      return <String>[];
    }
  }

  /// Store translation in cache for persistence
  Future<bool> cacheTranslation({
    required String sourceText,
    required String targetLanguage,
    required String translatedText,
  }) async {
    try {
      await _supabaseClient.from('translation_cache').insert(<String, dynamic>{
        'source_text': sourceText,
        'target_language': targetLanguage,
        'translated_text': translatedText,
      });
      return true;
    } catch (e) {
      debugPrint('Error caching translation: $e');
      return false;
    }
  }

  /// Real-time subscription to group member status
  /// Returns a stream of member updates
  ///
  /// NOTE: This is a placeholder. Real-time subscriptions require additional
  /// Supabase client configuration and are deferred for future implementation.
  Stream<List<TripMember>>? subscribeToGroupMembers(String groupId) {
    // TODO: Implement real-time member status updates when Supabase client is fully configured
    debugPrint('Real-time subscription placeholder for groupId: $groupId');
    return null;
  }

  static void setClient(dynamic client) {
    _supabaseClient = client;
  }
}
