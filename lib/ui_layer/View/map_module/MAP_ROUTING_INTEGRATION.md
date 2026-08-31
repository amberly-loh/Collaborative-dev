/// Map Module Integration Guide
/// How to integrate the routing workflow (A10) with the map module
/// Displays OSRM polyline and waypoints on Flutter Map
///
/// ============================================================================
/// INTEGRATION POINTS
/// ============================================================================
///
/// The routing workflow sends route data from Collaborative Planning to Map:
///
/// collab_plan/ (Routing calculation)
///    ↓
/// route_display_view.dart (Show route details)
///    ↓
/// "View on Map" button
///    ↓
/// map_module_view.dart (Display polyline + markers)
///
/// ============================================================================
/// ROUTE DATA STRUCTURE
/// ============================================================================
///
/// RouteData contains:
/// {
///   distance: double (meters),
///   duration: double (seconds),
///   polyline: String (encoded polyline),
///   waypoints: List<RouteWaypoint> {
///     name: String,
///     latitude: double,
///     longitude: double,
///   }
/// }
///
/// ============================================================================
/// IMPLEMENTATION: route_display_view.dart → map_module_view.dart
/// ============================================================================
///
/// 1. Modify RouteDisplayView "View on Map" button:
///
///   ElevatedButton.icon(
///     icon: const Icon(Icons.map),
///     label: const Text('View on Map'),
///     onPressed: () {
///       Navigator.of(context).pushNamed(
///         '/map_module',
///         arguments: MapRouteDisplayArgs(
///           route: widget.routeData,
///           activities: widget.activities,
///           dayIndex: widget.dayIndex,
///         ),
///       );
///     },
///   );
///
/// 2. Create MapRouteDisplayArgs class:
///
///   class MapRouteDisplayArgs {
///     MapRouteDisplayArgs({
///       required this.route,
///       required this.activities,
///       required this.dayIndex,
///     });
///
///     final RouteData route;
///     final List<ActivityItem> activities;
///     final int dayIndex;
///   }
///
/// 3. Modify map_module_view.dart to receive route args:
///
///   class MapModuleView extends StatefulWidget {
///     final MapRouteDisplayArgs? routeArgs;  // From navigation
///
///     @override
///     State<MapModuleView> createState() => _MapModuleViewState();
///   }
///
///   class _MapModuleViewState extends State<MapModuleView> {
///     @override
///     void initState() {
///       super.initState();
///       if (widget.routeArgs != null) {
///         _displayRoute(widget.routeArgs!);
///       }
///     }
///   }
///
/// ============================================================================
/// POLYLINE RENDERING
/// ============================================================================
///
/// Use flutter_map package to display polyline:
///
/// pubspec.yaml dependencies:
///   flutter_map: ^8.3.1
///   polyline_do: ^0.0.16
///
/// Code example:
///
///   import 'package:polyline_do/polyline_do.dart';
///   import 'package:flutter_map/flutter_map.dart';
///   import 'package:latlong2/latlong.dart';
///
///   void _displayRoute(MapRouteDisplayArgs args) {
///     // Decode polyline from OSRM response
///     final coordinates = PolylineDo.decodePolyline(args.route.polyline);
///     
///     // Convert to LatLng for flutter_map
///     final polylinePoints = coordinates.map(
///       (point) => LatLng(point.latitude, point.longitude),
///     ).toList();
///
///     // Create polyline layer
///     final polylineLayer = PolylineLayer(
///       polylines: [
///         Polyline(
///           points: polylinePoints,
///           color: Colors.blue,
///           strokeWidth: 4.0,
///           isDotted: false,
///         ),
///       ],
///     );
///
///     // Create markers for waypoints (activities)
///     final markerLayers = MarkerLayer(
///       markers: [
///         for (int i = 0; i < args.activities.length; i++)
///           Marker(
///             width: 40.0,
///             height: 40.0,
///             point: LatLng(
///               args.activities[i].latitude,
///               args.activities[i].longitude,
///             ),
///             builder: (ctx) => CircleAvatar(
///               child: Text('${i + 1}'),
///             ),
///           ),
///       ],
///     );
///
///     // Add to map
///     mapController.move(
///       LatLng(
///         args.activities[0].latitude,
///         args.activities[0].longitude,
///       ),
///       13.0,
///     );
///
///     // Update map layers
///     setState(() {
///       mapLayers.add(polylineLayer);
///       mapLayers.add(markerLayers);
///     });
///   }
///
/// ============================================================================
/// MAP DISPLAY WITH ROUTE INFO
/// ============================================================================
///
/// Show route details panel:
///
///   Stack(
///     children: [
///       FlutterMap(
///         mapController: mapController,
///         options: MapOptions(
///           initialCenter: initialPoint,
///           initialZoom: 13.0,
///         ),
///         children: mapLayers,
///       ),
///
///       // Route info panel (bottom)
///       if (displayingRoute)
///         Positioned(
///           bottom: 0,
///           left: 0,
///           right: 0,
///           child: Container(
///             padding: EdgeInsets.all(16),
///             decoration: BoxDecoration(
///               color: Colors.white,
///               borderRadius: BorderRadius.vertical(
///                 top: Radius.circular(16),
///               ),
///             ),
///             child: Column(
///               mainAxisSize: MainAxisSize.min,
///               children: [
///                 Text(
///                   'Day ${routeArgs.dayIndex + 1} Route',
///                   style: TextStyle(
///                     fontSize: 18,
///                     fontWeight: FontWeight.bold,
///                   ),
///                 ),
///                 SizedBox(height: 12),
///                 Row(
///                   mainAxisAlignment: MainAxisAlignment.spaceAround,
///                   children: [
///                     _InfoCard(
///                       'Distance',
///                       formatDistance(routeArgs.route.distance),
///                     ),
///                     _InfoCard(
///                       'Duration',
///                       formatDuration(routeArgs.route.duration),
///                     ),
///                     _InfoCard(
///                       'Stops',
///                       '${routeArgs.activities.length}',
///                     ),
///                   ],
///                 ),
///               ],
///             ),
///           ),
///         ),
///     ],
///   );
///
/// ============================================================================
/// NAVIGATION SETUP
/// ============================================================================
///
/// In main.dart or app_shell_view.dart router setup:
///
///   routes: {
///     '/collab_plan': (context) => CollaborativePlanView(...),
///     '/map_module': (context) {
///       final args = ModalRoute.of(context)?.settings.arguments
///           as MapRouteDisplayArgs?;
///       return MapModuleView(routeArgs: args);
///     },
///   }
///
/// Or with GoRouter (recommended):
///
///   GoRoute(
///     path: '/map',
///     name: 'map_route_display',
///     builder: (context, state) {
///       final args = state.extra as MapRouteDisplayArgs?;
///       return MapModuleView(routeArgs: args);
///     },
///   )
///
/// ============================================================================
/// WORKFLOW SUMMARY
/// ============================================================================
///
/// A10.1: User in collab_plan → clicks "View Day X Route"
///
/// A10.2: ViewModel retrieves coordinates from ActivityItem.latitude/longitude
///
/// A10.3: ViewModel → Repository → OSRMRoutingService.calculateRoute()
///        Returns RouteData with polyline, distance, duration
///
/// A10.4: Display notification: "Redirecting to map to show Day X route..."
///        Show RouteDisplayView dialog with route summary
///
/// A10.5: User clicks "View on Map"
///        Navigate to MapModuleView with MapRouteDisplayArgs
///
/// Map Module:
///   1. Decode polyline to coordinates
///   2. Convert to LatLng points
///   3. Create PolylineLayer with blue polyline
///   4. Create MarkerLayer with numbered waypoints
///   5. Center map on first waypoint, zoom 13
///   6. Display route info in bottom panel
///   7. Allow user to interact with map (zoom, pan, etc.)
///
/// ============================================================================
/// TESTING
/// ============================================================================
///
/// Test Cases:
/// 1. Click "View Day X Route" button → route calculates
/// 2. Polyline displays correctly on map
/// 3. Markers show at each activity location
/// 4. Distance and duration are accurate
/// 5. Route info panel displays correctly
/// 6. Back button returns to collab_plan view
/// 7. Multiple routes can be displayed (switch days)
/// 8. Route display works with different device sizes
/// 9. Map handles zoom/pan interactions
/// 10. Route persists when switching between tabs
///
/// ============================================================================
