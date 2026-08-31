/// Day Tabs Component Builder
/// Displays day tabs and allows selection
///
/// MVVM Pattern: Uses ViewModel for state, delegates all operations to ViewModel

import 'package:flutter/material.dart';

import '../../../../../core/constants/collab_messages.dart';
import '../../../../../data_layer/Models/collaborative_models.dart' hide HeritagePlace;
import '../../../../ViewModel/collaborative_planning_view_model.dart';
import '../../dialogs/route_display_view.dart';

class DayTabsBuilder extends StatelessWidget {
  const DayTabsBuilder({
    super.key,
    required this.viewModel,
    required this.notify,
  });

  final CollaborativePlanningViewModel viewModel;
  final void Function(String, Color) notify;

  @override
  Widget build(BuildContext context) {
    if (viewModel.days.isEmpty) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: List<Widget>.generate(
          viewModel.days.length,
          (index) => _buildDayTab(context, index),
        ),
      ),
    );
  }

  Widget _buildDayTab(BuildContext context, int index) {
    final day = viewModel.days[index];
    final isActive = viewModel.dayIndex == index;
    final hasActivities = day.activities.isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: <Widget>[
          // Day tab button with context menu
          GestureDetector(
            onLongPress: () => _showDayContextMenu(context, day),
            onTap: () => viewModel.setDay(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? Colors.blue : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
                border: isActive
                    ? Border.all(color: Colors.blue.shade700, width: 2)
                    : null,
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    day.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                      color: isActive ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.activities.length} cards',
                    style: TextStyle(
                      fontSize: 10,
                      color: isActive ? Colors.white70 : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),

          // View route button (A10: View Day X Route)
          if (hasActivities && day.activities.length >= 2)
            GestureDetector(
              onTap: () => _viewDayRoute(context, index),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.green),
                ),
                child: Text(
                  'View Route',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// A10.1: User clicks "View Day X Route"
  Future<void> _viewDayRoute(BuildContext context, int dayIndex) async {
    final day = viewModel.days[dayIndex];

    // A10.2: System retrieve coordinate stored in card structure [C9]
    if (day.activities.length < 2) {
      notify(
        CollabMessages.routeUnavailable,
        Colors.orange,
      );
      return;
    }

    // Show loading dialog
    if (context.mounted) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Calculating route...'),
            ],
          ),
        ),
      );
    }

    try {
      // A10.3: System send coordinate and request to OSRM routing [C2] [FR401_6]
      final routeData = await viewModel.calculateDayRoute();

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
      }

      if (routeData != null) {
        // A10.4: System display notification banner [M26]
        notify(
          CollabMessages.redirectingToMapRoute(dayIndex + 1),
          Colors.blue,
        );

        // Display route in a bottom sheet or dialog
        if (context.mounted) {
          _showRouteDisplaySheet(context, dayIndex, routeData);
        }
      } else {
        notify(
          CollabMessages.routeUnavailable,
          Colors.red,
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
      }
      notify(
        'Error calculating route: $e',
        Colors.red,
      );
    }

    // A10.5: use case end
  }

  /// Display route information in a bottom sheet
  void _showRouteDisplaySheet(
    BuildContext context,
    int dayIndex,
    RouteData routeData,
  ) {
    final day = viewModel.days[dayIndex];

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) => RouteDisplayView(
        dayIndex: dayIndex,
        routeData: routeData,
        activities: day.activities,
        onViewOnMap: () {
          // TODO: Integrate with map module to display route polyline
          // This will navigate to map_module_view with route coordinates
          notify(
            'Navigating to map view...',
            Colors.blue,
          );
        },
      ),
    );
  }

  void _showDayContextMenu(BuildContext context, PlanDay day) {
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Day'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Show edit day dialog
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete Day', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Day'),
                    content: Text(
                      CollabMessages.deleteDateTabConfirmation(day.label),
                    ),
                    actions: <Widget>[
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );

                if (confirmed == true) {
                  final success = await viewModel.deleteDayTab(day);
                  if (success) {
                    notify(CollabMessages.dateTabRemovedSuccess, Colors.green);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
