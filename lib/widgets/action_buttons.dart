import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ActionButtons extends StatelessWidget {
  final VoidCallback onCalculate;
  final VoidCallback onSave;
  final VoidCallback onNew;
  final VoidCallback onSearch;
  final VoidCallback onUpdate;
  final VoidCallback onDelete;
  final VoidCallback onViewDB;
  final VoidCallback onPrint;

  const ActionButtons({
    Key? key,
    required this.onCalculate,
    required this.onSave,
    required this.onNew,
    required this.onSearch,
    required this.onUpdate,
    required this.onDelete,
    required this.onViewDB,
    required this.onPrint,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Colors.grey),
            const SizedBox(height: 16),

            // First Button Row
            Row(
              children: [
                Expanded(
                  child: _buildActionButton('Calculate', Colors.green, onCalculate),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton('Save', Colors.green, onSave),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton('New', Colors.blue, onNew),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Second Button Row
            Row(
              children: [
                Expanded(
                  child: _buildActionButton('Search', Colors.blue, onSearch),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton('Update', Colors.blue, onUpdate),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton('Exit', Colors.red, () {
                    _showExitDialog(context);
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Third Button Row
            Row(
              children: [
                Expanded(
                  child: _buildActionButton('Delete', Colors.red, onDelete),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton('Database', Colors.blue, onViewDB),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildActionButton('Print', Colors.green, () {
                    onPrint();
                  }),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String text, Color color, VoidCallback onPressed) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Exit App'),
          content: const Text('Are you sure you want to exit?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // SystemNavigator.pop() is a no-op on web and can leave the
                // user on a blank tab, so only close the app on native.
                if (!kIsWeb) {
                  SystemNavigator.pop();
                }
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}