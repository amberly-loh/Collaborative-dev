/// Route Display View
/// Shows calculated route from OSRM with polyline visualization
/// Integrates with map module to display route
///
/// A10: View Day X Route workflow implementation
/// - Retrieves coordinates from activity cards
/// - Calls OSRM routing service through ViewModel
/// - Displays route information and polyline
library;

import 'package:flutter/material.dart';

import '../../../../../data_layer/Models/collaborative_models.dart';

class RouteDisplayView extends StatefulWidget {
  const RouteDisplayView({
    super.key,
    required this.dayIndex,
    required this.routeData,
    required this.activities,
    required this.onViewOnMap,
  });

  final int dayIndex;
  final RouteData routeData;
  final List<ActivityItem> activities;
  final VoidCallback onViewOnMap;

  @override
  State<RouteDisplayView> createState() => _RouteDisplayViewState();
}

class _RouteDisplayViewState extends State<RouteDisplayView> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Scaffold(
        appBar: AppBar(
          title: Text('Day ${widget.dayIndex + 1} Route'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Column(
          children: <Widget>[
            // Route summary card
            _buildRouteSummary(),
            
            // Waypoints list
            Expanded(
              child: _buildWaypointsList(),
            ),
            
            // Action buttons
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Route Summary',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _buildMetricCard(
                'Distance',
                _formatDistance(widget.routeData.distance),
              ),
              _buildMetricCard(
                'Duration',
                _formatDuration(widget.routeData.duration),
              ),
              _buildMetricCard(
                'Stops',
                '${widget.activities.length}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String label, String value) {
    return Column(
      children: <Widget>[
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildWaypointsList() {
    return ListView.builder(
      itemCount: widget.activities.length,
      itemBuilder: (context, index) {
        final activity = widget.activities[index];
        return ListTile(
          leading: CircleAvatar(
            child: Text('${index + 1}'),
          ),
          title: Text(activity.title),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(activity.time),
              Text(activity.location),
            ],
          ),
          trailing: Icon(
            index == 0
                ? Icons.location_on
                : index == widget.activities.length - 1
                    ? Icons.flag
                    : Icons.stop_circle,
            color: Colors.blue,
          ),
        );
      },
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.map),
              label: const Text('View on Map'),
              onPressed: () {
                widget.onViewOnMap();
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return '${meters.toStringAsFixed(0)} m';
  }

  String _formatDuration(double seconds) {
    final hours = (seconds / 3600).floor();
    final minutes = ((seconds % 3600) / 60).floor();
    
    if (hours > 0) {
      return '$hours h ${minutes}m';
    }
    return '${minutes}m';
  }
}
