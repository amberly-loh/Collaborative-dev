/// History Tab - Shows past travel plans
/// 
/// MVVM Compliance: Communicates only with CollaborativePlanningViewModel
library;

import 'package:flutter/material.dart';

import '../../../../core/constants/collab_messages.dart';
import '../../../ViewModel/collaborative_planning_view_model.dart';

class PlanHistoryTab extends StatefulWidget {
  const PlanHistoryTab({
    super.key,
    required this.viewModel,
    required this.notify,
  });

  final CollaborativePlanningViewModel viewModel;
  final void Function(String, Color) notify;

  @override
  State<PlanHistoryTab> createState() => _PlanHistoryTabState();
}

class _PlanHistoryTabState extends State<PlanHistoryTab> {
  @override
  Widget build(BuildContext context) {
    if (widget.viewModel.userPlans.isEmpty) {
      return Center(
        child: Text(CollabMessages.noSavedPlans),
      );
    }

    return ListView.builder(
      itemCount: widget.viewModel.userPlans.length,
      itemBuilder: (context, index) {
        final plan = widget.viewModel.userPlans[index];
        return ListTile(
          title: Text(plan.title),
          subtitle: Text(plan.description),
          trailing: const Icon(Icons.arrow_forward),
          onTap: () async {
            await widget.viewModel.openPlan(plan);
            if (mounted) {
              widget.notify('Plan loaded', Colors.green);
            }
          },
        );
      },
    );
  }
}
