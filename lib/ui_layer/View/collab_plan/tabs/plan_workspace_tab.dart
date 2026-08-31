/// Workspace Tab - Shows current active travel plan
/// 
/// MVVM Compliance:
/// - This view communicates ONLY with CollaborativePlanningViewModel
/// - All data operations go through ViewModel methods
/// - No direct repository or service calls
library;

import 'package:flutter/material.dart';

import '../../../../core/constants/collab_messages.dart';
import '../../../../data_layer/Models/app_models.dart';
import '../../../ViewModel/collaborative_planning_view_model.dart';
import 'components/day_tabs_builder.dart';
import 'components/activity_cards_builder.dart';
import 'components/empty_workspace_placeholder.dart';

class PlanWorkspaceTab extends StatefulWidget {
  const PlanWorkspaceTab({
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
  State<PlanWorkspaceTab> createState() => _PlanWorkspaceTabState();
}

class _PlanWorkspaceTabState extends State<PlanWorkspaceTab> {
  @override
  Widget build(BuildContext context) {
    // Check if user has any plans
    if (widget.viewModel.currentPlan == null) {
      return EmptyWorkspacePlaceholder(
        message: CollabMessages.noSavedPlans,
        onCreatePlan: _showCreatePlanDialog,
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: <Widget>[
          // Plan header with title
          _buildPlanHeader(),
          
          // Day tabs
          DayTabsBuilder(
            viewModel: widget.viewModel,
            notify: widget.notify,
          ),
          
          // Activity cards for active day
          ActivityCardsBuilder(
            viewModel: widget.viewModel,
            bookmarks: widget.bookmarks,
            onDiscover: widget.onDiscover,
            notify: widget.notify,
          ),
          
          // Time conflict indicator
          if (widget.viewModel.hasConflict)
            _buildConflictBanner(),
        ],
      ),
    );
  }

  Widget _buildPlanHeader() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.viewModel.currentPlan?.title ?? 'Untitled Plan',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.viewModel.currentPlan?.durationDays ?? 0} days',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (String value) {
                  if (value == 'export') {
                    _showExportPdfDialog();
                  } else if (value == 'delete') {
                    _showDeletePlanDialog();
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'export',
                    child: Text('Export to PDF'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Text('Delete Plan'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConflictBanner() {
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.warning_rounded,
            color: Colors.orange.shade700,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  CollabMessages.timeConflictDetected(1),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  CollabMessages.clickToResolveOverlap,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCreatePlanDialog() {
    // Dialog implementation for creating new plan
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Create New Plan'),
        content: const Text('Plan creation dialog'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showExportPdfDialog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Export to PDF'),
        content: Text(CollabMessages.confirmExportPdf),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await widget.viewModel.exportPlanToPdf();
              if (mounted) {
                widget.notify(CollabMessages.exportPdfSuccess, Colors.green);
              }
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  void _showDeletePlanDialog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete Plan'),
        content: Text(
          CollabMessages.deletePlanConfirmation(
            widget.viewModel.currentPlan?.title ?? 'Plan',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              if (widget.viewModel.currentPlan != null) {
                final success = await widget.viewModel
                    .deletePlan(widget.viewModel.currentPlan!.id);
                if (mounted && success) {
                  widget.notify(CollabMessages.planDeletedSuccess, Colors.green);
                }
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
