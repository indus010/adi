import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../utils/responsive.dart';
import 'sidebar.dart';

class BaseScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final bool showBack;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  final String? backRoute;

  const BaseScaffold({
    super.key, 
    required this.title, 
    required this.body, 
    this.showBack = true,
    this.actions,
    this.onBack,
    this.backRoute,
  });

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, isMobile) {
        final content = Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(title),
            leading: showBack ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                if (onBack != null) {
                  onBack!();
                } else if (backRoute != null) {
                  GoRouter.of(context).go(backRoute!);
                } else {
                  // Default: go back in navigation history, or to dashboard
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    GoRouter.of(context).go(isMobile ? '/?openDrawer=1' : '/');
                  }
                }
              },
            ) : null,
            actions: actions,
          ),
          body: SafeArea(child: body),
        );

        if (isMobile) return content;

        // Desktop wrapper with sidebar if we are deep navigating
        return Scaffold(
          body: Row(
            children: [
              const Sidebar(),
              Expanded(child: content),
            ],
          ),
        );
      },
    );
  }
}

