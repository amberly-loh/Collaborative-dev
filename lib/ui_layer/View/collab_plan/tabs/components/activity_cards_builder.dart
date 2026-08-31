/// Activity Cards Component Builder
/// Displays and manages itinerary cards for the active day
///
/// MVVM Pattern: All operations delegated to ViewModel

import 'package:flutter/material.dart';

import '../../../../../core/constants/collab_messages.dart';
import '../../../../../data_layer/Models/app_models.dart' hide ActivityItem;
import '../../../../../data_layer/Models/collaborative_models.dart' hide HeritagePlace;
import '../../../../ViewModel/collaborative_planning_view_model.dart';

class ActivityCardsBuilder extends StatelessWidget {
  const ActivityCardsBuilder({
    super.key,
    required this.viewModel,
    required this.bookmarks,
    required this.onDiscover,
    required this.notify,
  });

  final CollaborativePlanningViewModel viewModel;
  final List<HeritagePlace> bookmarks;
  final VoidCallback onDiscover;
  final void Function(String, Color) notify;

  @override
  Widget build(BuildContext context) {
    if (viewModel.activeDay == null || viewModel.activeDay!.activities.isEmpty) {
      return _buildEmptyState();
    }

    return ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      onReorder: (int oldIndex, int newIndex) {
        viewModel.reorderActivities(oldIndex, newIndex);
        notify(CollabMessages.scheduleAutoAdjusted, Colors.blue);
      },
      children: List<Widget>.generate(
        viewModel.activeDay!.activities.length,
        (index) {
          final activity = viewModel.activeDay!.activities[index];
          return _buildActivityCard(context, activity, index);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.calendar_today,
            size: 48,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'No activities for this day',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Card'),
            onPressed: () => _showAddActivityDialog(),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.explore),
            label: const Text('Discover Places'),
            onPressed: onDiscover,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(
    BuildContext context,
    ActivityItem activity,
    int index,
  ) {
    return Card(
      key: ValueKey<String>(activity.id),
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 50,
          alignment: Alignment.center,
          child: Text(
            activity.time,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        title: Text(activity.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(activity.location),
            if (activity.notes.isNotEmpty)
              Text(
                activity.notes,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (String value) {
            if (value == 'edit') {
              _showEditActivityDialog(context, activity);
            } else if (value == 'delete') {
              _showDeleteActivityDialog(context, activity);
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(
              value: 'edit',
              child: Text('Edit'),
            ),
            const PopupMenuItem<String>(
              value: 'delete',
              child: Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddActivityDialog() {
    // TODO: Implement add activity dialog
  }

  void _showEditActivityDialog(BuildContext context, ActivityItem activity) {
    // TODO: Implement edit activity dialog
  }

  void _showDeleteActivityDialog(BuildContext context, ActivityItem activity) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete Card'),
        content: Text(CollabMessages.deleteCardConfirmation(activity.title)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await viewModel.deleteActivity(activity);
              if (success) {
                notify(CollabMessages.cardRemovedSuccess, Colors.green);
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
