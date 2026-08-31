/// Groups Tab - Shows collaborative groups
/// 
/// MVVM Compliance: Communicates only with CollaborativePlanningViewModel
library;

import 'package:flutter/material.dart';

import '../../../ViewModel/collaborative_planning_view_model.dart';

class PlanGroupsTab extends StatefulWidget {
  const PlanGroupsTab({
    super.key,
    required this.viewModel,
    required this.notify,
  });

  final CollaborativePlanningViewModel viewModel;
  final void Function(String, Color) notify;

  @override
  State<PlanGroupsTab> createState() => _PlanGroupsTabState();
}

class _PlanGroupsTabState extends State<PlanGroupsTab> {
  @override
  Widget build(BuildContext context) {
    if (widget.viewModel.currentGroup == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(Icons.people_outline, size: 48),
            const SizedBox(height: 16),
            const Text('No active group'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _showJoinGroupDialog,
              child: const Text('Join Group'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: <Widget>[
          // Group header
          _buildGroupHeader(),
          
          // Members list
          _buildMembersList(),
          
          // Leave group button
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.exit_to_app),
              label: const Text('Leave Group'),
              onPressed: _showLeaveGroupDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupHeader() {
    final group = widget.viewModel.currentGroup;
    if (group == null) return const SizedBox.shrink();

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
          Text(
            group.name,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(Icons.code, size: 14),
              const SizedBox(width: 4),
              Text('Code: ${group.inviteCode}'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.viewModel.groupMembers.length} member(s)',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            'Members',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.viewModel.groupMembers.length,
          itemBuilder: (context, index) {
            final member = widget.viewModel.groupMembers[index];
            return ListTile(
              leading: CircleAvatar(
                child: Text(member.initials),
              ),
              title: Text(member.name),
              subtitle: Text('${member.role.name} • ${member.isOnline ? 'Online' : 'Offline'}'),
              trailing: member.isOnline
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            );
          },
        ),
      ],
    );
  }

  void _showJoinGroupDialog() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Join Group'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter invite code',
            border: OutlineInputBorder(),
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
              final success = await widget.viewModel
                  .joinGroupWithCode(controller.text.trim());
              if (mounted) {
                widget.notify(
                  success ? 'Group joined!' : 'Invalid code',
                  success ? Colors.green : Colors.red,
                );
              }
            },
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }

  void _showLeaveGroupDialog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Leave Group'),
        content: const Text('Are you sure you want to leave this group?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await widget.viewModel.leaveGroup();
              if (mounted && success) {
                widget.notify('Left group', Colors.green);
              }
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }
}
