/// Main Collaborative Planning View Module
/// Entry point for all collaborative planning UI
///
/// This view follows strict MVVM architecture:
/// - View layer communicates ONLY with ViewModel
/// - ViewModel delegates to Repository
/// - Repository orchestrates Services (Supabase, OSM, OSRM, Google Translate)
/// - NO direct service calls from Views

import 'package:flutter/material.dart';

import '../../../data_layer/Models/app_models.dart';
import '../../ViewModel/collaborative_planning_view_model.dart';
import 'tabs/plan_workspace_tab.dart';
import 'tabs/plan_history_tab.dart';
import 'tabs/plan_groups_tab.dart';

class CollaborativePlanView extends StatefulWidget {
  const CollaborativePlanView({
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
  State<CollaborativePlanView> createState() => _CollaborativePlanViewState();
}

class _CollaborativePlanViewState extends State<CollaborativePlanView> {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.viewModel,
    builder: (BuildContext context, _) => Column(
      children: <Widget>[
        _buildSectionTabs(),
        Expanded(
          child: _buildSectionContent(),
        ),
      ],
    ),
  );

  Widget _buildSectionTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F3F6),
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          children: <Widget>[
            _buildTab(
              PlanSection.workspace,
              'My trip',
              Icons.calendar_month_rounded,
            ),
            _buildTab(
              PlanSection.history,
              'Trips (${widget.viewModel.userPlans.length})',
              Icons.history_rounded,
            ),
            _buildTab(
              PlanSection.groups,
              'Groups',
              Icons.people_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(
    PlanSection section,
    String label,
    IconData icon,
  ) {
    final isActive = widget.viewModel.section == section;
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.viewModel.setSection(section),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                icon,
                size: 18,
                color: isActive ? Colors.blue : Colors.grey,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? Colors.blue : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionContent() {
    switch (widget.viewModel.section) {
      case PlanSection.workspace:
        return PlanWorkspaceTab(
          viewModel: widget.viewModel,
          bookmarks: widget.bookmarks,
          onDiscover: widget.onDiscover,
          notify: widget.notify,
        );
      case PlanSection.history:
        return PlanHistoryTab(
          viewModel: widget.viewModel,
          notify: widget.notify,
        );
      case PlanSection.groups:
        return PlanGroupsTab(
          viewModel: widget.viewModel,
          notify: widget.notify,
        );
    }
  }
}
