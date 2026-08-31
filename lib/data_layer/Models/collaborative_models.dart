/// Collaborative Planning Data Models for UC401 and UC402
/// Follows MVVM architecture with clear separation of concerns

enum MemberRole { admin, member }

/// Represents a group member in collaborative trip planning
class TripMember {
  TripMember({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.initials,
    this.isOnline = false,
    this.joinedAt,
  });

  final String id;
  final String userId;
  String name;
  String email;
  MemberRole role;
  String initials;
  bool isOnline;
  DateTime? joinedAt;

  /// Convert to JSON for Supabase
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'user_id': userId,
    'name': name,
    'email': email,
    'role': role.name,
    'initials': initials,
    'is_online': isOnline,
    'joined_at': joinedAt?.toIso8601String(),
  };

  /// Create from JSON
  factory TripMember.fromJson(Map<String, dynamic> json) => TripMember(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: MemberRole.values.firstWhere(
      (e) => e.name == json['role'],
      orElse: () => MemberRole.member,
    ),
    initials: json['initials'] as String,
    isOnline: json['is_online'] as bool? ?? false,
    joinedAt: json['joined_at'] != null
        ? DateTime.parse(json['joined_at'] as String)
        : null,
  );
}

/// Represents a trip group for collaborative planning (UC402)
class TripGroup {
  TripGroup({
    required this.id,
    required this.planId,
    required this.name,
    required this.inviteCode,
    required this.members,
    required this.createdBy,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String planId;
  String name;
  String inviteCode;
  List<TripMember> members;
  String createdBy; // User ID of admin
  DateTime createdAt;
  DateTime? updatedAt;

  /// Convert to JSON for Supabase
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'plan_id': planId,
    'name': name,
    'invite_code': inviteCode,
    'created_by': createdBy,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
  };

  /// Create from JSON
  factory TripGroup.fromJson(Map<String, dynamic> json) => TripGroup(
    id: json['id'] as String,
    planId: json['plan_id'] as String,
    name: json['name'] as String,
    inviteCode: json['invite_code'] as String,
    members: <TripMember>[],
    createdBy: json['created_by'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: json['updated_at'] != null
        ? DateTime.parse(json['updated_at'] as String)
        : null,
  );
}

/// Represents a travel plan (UC401)
class TravelPlan {
  TravelPlan({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.days,
    this.group,
    this.savedPlaces = const <HeritagePlace>[],
    this.recommendations = const <String>[],
    this.createdAt,
    this.updatedAt,
    this.isArchived = false,
  });

  final String id;
  final String userId;
  String title;
  String description;
  DateTime startDate;
  DateTime endDate;
  List<PlanDay> days;
  TripGroup? group;
  List<HeritagePlace> savedPlaces;
  List<String> recommendations;
  DateTime? createdAt;
  DateTime? updatedAt;
  bool isArchived;

  /// Calculate total duration
  int get durationDays => endDate.difference(startDate).inDays + 1;

  /// Convert to JSON for Supabase
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'user_id': userId,
    'title': title,
    'description': description,
    'start_date': startDate.toIso8601String(),
    'end_date': endDate.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'is_archived': isArchived,
  };

  /// Create from JSON
  factory TravelPlan.fromJson(
    Map<String, dynamic> json, {
    List<PlanDay> days = const <PlanDay>[],
    TripGroup? group,
    List<HeritagePlace> savedPlaces = const <HeritagePlace>[],
    List<String> recommendations = const <String>[],
  }) => TravelPlan(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    startDate: DateTime.parse(json['start_date'] as String),
    endDate: DateTime.parse(json['end_date'] as String),
    days: days,
    group: group,
    savedPlaces: savedPlaces,
    recommendations: recommendations,
    createdAt: json['created_at'] != null
        ? DateTime.parse(json['created_at'] as String)
        : null,
    updatedAt: json['updated_at'] != null
        ? DateTime.parse(json['updated_at'] as String)
        : null,
    isArchived: json['is_archived'] as bool? ?? false,
  );
}

/// Route data from OSRM (Routing Service)
class RouteData {
  RouteData({
    required this.distance,
    required this.duration,
    required this.polyline,
    required this.waypoints,
  });

  final double distance; // in meters
  final double duration; // in seconds
  final String polyline; // encoded polyline
  final List<RouteWaypoint> waypoints;

  /// Create from OSRM API response
  factory RouteData.fromJson(Map<String, dynamic> json) => RouteData(
    distance: (json['distance'] as num).toDouble(),
    duration: (json['duration'] as num).toDouble(),
    polyline: json['geometry'] as String? ?? '',
    waypoints: <RouteWaypoint>[],
  );
}

/// Waypoint in a route
class RouteWaypoint {
  RouteWaypoint({
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final double latitude;
  final double longitude;
}

/// Location search result from OSM Nominatim
class LocationResult {
  LocationResult({
    required this.id,
    required this.name,
    required this.displayName,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.type = 'place',
  });

  final String id;
  final String name;
  final String displayName;
  final double latitude;
  final double longitude;
  final String address;
  final String type;

  /// Create from OSM Nominatim API response
  factory LocationResult.fromJson(Map<String, dynamic> json) => LocationResult(
    id: json['osm_id'].toString(),
    name: json['name'] as String? ?? '',
    displayName: json['display_name'] as String? ?? '',
    latitude: double.parse(json['lat'].toString()),
    longitude: double.parse(json['lon'].toString()),
    address: json['address'] != null
        ? (json['address'] as Map<String, dynamic>)
            .values
            .whereType<String>()
            .join(', ')
        : '',
    type: json['type'] as String? ?? 'place',
  );
}

/// Translation result from Google Translate
class TranslationResult {
  TranslationResult({
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.originalText,
    required this.translatedText,
  });

  final String sourceLanguage;
  final String targetLanguage;
  final String originalText;
  final String translatedText;

  /// Create from Google Translate API response
  factory TranslationResult.fromJson(Map<String, dynamic> json) =>
      TranslationResult(
        sourceLanguage: json['source_language'] as String? ?? 'en',
        targetLanguage: json['target_language'] as String? ?? 'en',
        originalText: json['original_text'] as String? ?? '',
        translatedText: json['translated_text'] as String? ?? '',
      );
}

/// Represents a plan day with activities (UC401)
class PlanDay {
  PlanDay({
    required this.id,
    required this.planId,
    required this.date,
    required this.label,
    this.activities = const <ActivityItem>[],
  });

  final String id;
  final String planId;
  DateTime date;
  String label; // e.g., "Day 1", "Penang"
  List<ActivityItem> activities;

  /// Convert to JSON for Supabase
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'plan_id': planId,
    'date': date.toIso8601String(),
    'label': label,
  };

  /// Create from JSON
  factory PlanDay.fromJson(
    Map<String, dynamic> json, {
    List<ActivityItem> activities = const <ActivityItem>[],
  }) =>
      PlanDay(
        id: json['id'] as String,
        planId: json['plan_id'] as String,
        date: DateTime.parse(json['date'] as String),
        label: json['label'] as String? ?? 'Day',
        activities: activities,
      );
}

/// Represents a single activity/card in the itinerary (UC401)
class ActivityItem {
  ActivityItem({
    required this.id,
    this.dayId = '',
    required this.time,
    required this.title,
    required this.location,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.notes = '',
    this.transit = '',
  });

  final String id;
  final String dayId;
  String time; // HH:mm format
  String title;
  String location;
  String category; // e.g., "Heritage Site", "Restaurant"
  double latitude;
  double longitude;
  String notes;
  String transit; // Transportation method to next activity

  /// Convert to JSON for Supabase
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'day_id': dayId,
    'time': time,
    'title': title,
    'location': location,
    'category': category,
    'latitude': latitude,
    'longitude': longitude,
    'notes': notes,
    'transit': transit,
  };

  /// Create from JSON
  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
    id: json['id'] as String,
    dayId: json['day_id'] as String,
    time: json['time'] as String? ?? '09:00',
    title: json['title'] as String? ?? '',
    location: json['location'] as String? ?? '',
    category: json['category'] as String? ?? '',
    latitude: double.parse(json['latitude'].toString()),
    longitude: double.parse(json['longitude'].toString()),
    notes: json['notes'] as String? ?? '',
    transit: json['transit'] as String? ?? '',
  );
}

/// Represents a heritage place (for recommendations and bookmarks)
class HeritagePlace {
  HeritagePlace({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.category = 'Heritage',
    this.imageUrl,
    this.rating = 0.0,
  });

  final String id;
  String name;
  String description;
  double latitude;
  double longitude;
  String address;
  String category;
  String? imageUrl;
  double rating;

  /// Convert to JSON
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'description': description,
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'category': category,
    'image_url': imageUrl,
    'rating': rating,
  };

  /// Create from JSON
  factory HeritagePlace.fromJson(Map<String, dynamic> json) => HeritagePlace(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    latitude: double.parse(json['latitude'].toString()),
    longitude: double.parse(json['longitude'].toString()),
    address: json['address'] as String? ?? '',
    category: json['category'] as String? ?? 'Heritage',
    imageUrl: json['image_url'] as String?,
    rating: double.parse(json['rating'].toString()),
  );
}
