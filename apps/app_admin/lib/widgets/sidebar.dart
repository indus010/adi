import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      width: 240,
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              children: [
                Icon(Icons.admin_panel_settings, color: theme.colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Text('Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: theme.textTheme.bodyLarge?.color)),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: const [
                SidebarButton(label: 'Dashboard', icon: Icons.dashboard, route: '/'),
                SidebarButton(label: 'Users', icon: Icons.group, route: '/users'),
                SidebarButton(label: 'Counsellors', icon: Icons.psychology, route: '/counsellors'),
                SidebarButton(label: 'Doctors', icon: Icons.local_hospital, route: '/doctors'),
                SidebarButton(label: 'Sessions', icon: Icons.video_chat, route: '/sessions'),
                SidebarButton(label: 'Support Groups', icon: Icons.groups, route: '/support-groups'),
                SidebarButton(label: 'Finance', icon: Icons.bar_chart, route: '/finance'),
                SidebarButton(label: 'Flags & Safety', icon: Icons.shield, route: '/flags'),
                SidebarButton(label: 'Settings', icon: Icons.settings, route: '/settings'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SidebarButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final String route;
  const SidebarButton({required this.label, required this.icon, required this.route, super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    final currentLocation = router.routeInformationProvider.value.uri.toString();
    final isSelected = currentLocation == route;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: isSelected ? theme.colorScheme.primaryContainer : Colors.transparent,
      ),
      child: ListTile(
        leading: Icon(
          icon, 
          color: isSelected 
            ? theme.colorScheme.primary 
            : (isDark ? Colors.grey[400] : Colors.grey[600])
        ),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected 
              ? theme.colorScheme.primary 
              : theme.textTheme.bodyLarge?.color,
          ),
        ),
        onTap: () => router.go(route),
      ),
    );
  }
}