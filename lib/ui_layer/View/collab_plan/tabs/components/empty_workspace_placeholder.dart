/// Empty Workspace Placeholder Component
/// Shows when user has no plans
library;

import 'package:flutter/material.dart';

class EmptyWorkspacePlaceholder extends StatelessWidget {
  const EmptyWorkspacePlaceholder({
    super.key,
    required this.message,
    required this.onCreatePlan,
  });

  final String message;
  final VoidCallback onCreatePlan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.calendar_month,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 24),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Create Your First Plan'),
            onPressed: onCreatePlan,
          ),
        ],
      ),
    );
  }
}
