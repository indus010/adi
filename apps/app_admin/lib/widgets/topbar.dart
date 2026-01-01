import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:common/api/api_client.dart';

class Topbar extends StatelessWidget {
  final VoidCallback? onMenuPressed;
  final bool showBack;
  final VoidCallback? onBack;
  final String title;

  const Topbar({
    super.key,
    this.onMenuPressed,
    this.showBack = false,
    this.onBack,
    this.title = 'Admin Dashboard',
  });

  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final api = ApiClient();
      await api.logout();
      if (context.mounted) {
        context.go('/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.grey[800]! : Colors.grey.shade200
          )
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (showBack)
                IconButton(
                  icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                ),
              if (onMenuPressed != null)
                IconButton(
                  icon: Icon(Icons.menu, color: theme.iconTheme.color),
                  onPressed: onMenuPressed,
                ),
              const SizedBox(width: 8),
              Text(
                title, 
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  fontSize: 20,
                  color: theme.textTheme.bodyLarge?.color,
                )
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.logout, color: theme.iconTheme.color),
                tooltip: 'Logout',
                onPressed: () => _handleLogout(context),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => GoRouter.of(context).go('/profile'),
                child: Row(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Admin', 
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.bodyLarge?.color,
                          )
                        ),
                        Text(
                          'admin@wellbeing.app', 
                          style: TextStyle(
                            fontSize: 12, 
                            color: theme.textTheme.bodySmall?.color,
                          )
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      child: Icon(Icons.person, color: theme.colorScheme.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}