import 'package:flutter/material.dart';

import 'package:common/api/api_client.dart';
import '../widgets/localized_widget_mixin.dart';

class MyWellnessPlanPage extends StatefulWidget {
  const MyWellnessPlanPage({super.key});

  @override
  State<MyWellnessPlanPage> createState() => _MyWellnessPlanPageState();
}

class _MyWellnessPlanPageState extends State<MyWellnessPlanPage> with LocalizedWidgetMixin {
  final ApiClient _api = ApiClient();
  final Set<int> _updatingTaskIds = <int>{};

  bool _loading = true;
  bool _refreshing = false;
  String? _errorMessage;
  WellnessTaskSummary _summary = const WellnessTaskSummary(total: 0, completed: 0);
  List<WellnessTaskItem> _dailyTasks = const [];
  List<WellnessTaskItem> _eveningTasks = const [];
  List<WellnessTaskItem> _completedTasks = const [];

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _refreshing = true;
        _errorMessage = null;
      });
    }

    try {
      final data = await _api.fetchWellnessTasks();
      if (!mounted) return;
      // Separate tasks into active and completed
      final allTasks = [...data.daily, ...data.evening];
      final activeDaily = data.daily.where((t) => !t.isCompleted).toList();
      final activeEvening = data.evening.where((t) => !t.isCompleted).toList();
      final completed = allTasks.where((t) => t.isCompleted).toList();
      
      setState(() {
        _summary = data.summary;
        _dailyTasks = activeDaily;
        _eveningTasks = activeEvening;
        _completedTasks = completed;
        _loading = false;
        _refreshing = false;
      });
    } on ApiClientException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _loading = false;
        _refreshing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Something went wrong. Please try again. ($error)';
        _loading = false;
        _refreshing = false;
      });
    }
  }

  Future<void> _handleRefresh() => _loadTasks(showLoader: false);

  Future<void> _toggleTask(WellnessTaskItem task) async {
    setState(() {
      _updatingTaskIds.add(task.id);
    });

    try {
      final updated =
          await _api.toggleWellnessTaskCompletion(task.id, !task.isCompleted);

      if (!mounted) return;
      setState(() {
        _moveTaskToCompleted(updated);
        _updatingTaskIds.remove(task.id);
      });
    } on ApiClientException catch (error) {
      if (!mounted) return;
      setState(() {
        _updatingTaskIds.remove(task.id);
      });
      _showSnackBar(error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _updatingTaskIds.remove(task.id);
      });
      _showSnackBar('Unable to update task. Please try again. ($error)');
    }
  }

  Future<void> _promptAddTask(WellnessTaskCategory category) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add ${category.displayLabel} Item'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Describe your task',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null || result.isEmpty) {
      return;
    }

    await _addTask(result, category);
  }

  Future<void> _addTask(String title, WellnessTaskCategory category) async {
    try {
      final created =
          await _api.createWellnessTask(title: title, category: category);

      if (!mounted) return;
      setState(() {
        // New tasks are always not completed, so add to active lists
        switch (created.category) {
          case WellnessTaskCategory.daily:
            _dailyTasks = [..._dailyTasks, created];
            break;
          case WellnessTaskCategory.evening:
            _eveningTasks = [..._eveningTasks, created];
            break;
        }
        _recalculateSummary();
      });
      _showSnackBar('Task added');
    } on ApiClientException catch (error) {
      if (!mounted) return;
      _showSnackBar(error.message);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('Unable to add task. Please try again. ($error)');
    }
  }

  Future<void> _confirmDeleteTask(WellnessTaskItem task) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove task?'),
        content: Text(
          'Are you sure you want to delete "${task.title}" from your plan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) {
      return;
    }

    try {
      await _api.deleteWellnessTask(task.id);
      if (!mounted) return;
      setState(() {
        _removeTask(task);
        _recalculateSummary();
      });
      _showSnackBar('Task removed');
    } on ApiClientException catch (error) {
      if (!mounted) return;
      _showSnackBar(error.message);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('Unable to delete task. Please try again. ($error)');
    }
  }

  void _moveTaskToCompleted(WellnessTaskItem updated) {
    // Remove from active lists
    if (updated.category == WellnessTaskCategory.daily) {
      _dailyTasks = _dailyTasks.where((t) => t.id != updated.id).toList();
    } else {
      _eveningTasks = _eveningTasks.where((t) => t.id != updated.id).toList();
    }
    
    // Add to completed if it's completed, otherwise remove from completed
    if (updated.isCompleted) {
      // Remove if already exists, then add (to update it)
      _completedTasks = [
        ..._completedTasks.where((t) => t.id != updated.id),
        updated,
      ];
    } else {
      // Task was uncompleted, move it back to active list
      _completedTasks = _completedTasks.where((t) => t.id != updated.id).toList();
      if (updated.category == WellnessTaskCategory.daily) {
        _dailyTasks = [..._dailyTasks, updated];
      } else {
        _eveningTasks = [..._eveningTasks, updated];
      }
    }
    
    _recalculateSummary();
  }

  void _removeTask(WellnessTaskItem task) {
    if (task.category == WellnessTaskCategory.daily) {
      _dailyTasks = _dailyTasks.where((item) => item.id != task.id).toList();
    } else {
      _eveningTasks =
          _eveningTasks.where((item) => item.id != task.id).toList();
    }
    // Also remove from completed if it's there
    _completedTasks = _completedTasks.where((item) => item.id != task.id).toList();
  }

  void _recalculateSummary() {
    final allTasks = [..._dailyTasks, ..._eveningTasks, ..._completedTasks];
    _summary = WellnessTaskSummary(
      total: allTasks.length,
      completed: _completedTasks.length,
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'My Wellness Plan',
          style: TextStyle(
            color: theme.appBarTheme.foregroundColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            color: theme.appBarTheme.foregroundColor,
            tooltip: 'Refresh',
            onPressed: _loading ? null : () => _loadTasks(),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && !_refreshing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _loadTasks(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryCard(),
                const SizedBox(height: 24),
                _buildTaskSection(
                  category: WellnessTaskCategory.daily,
                  tasks: _dailyTasks,
                ),
                const SizedBox(height: 32),
                _buildTaskSection(
                  category: WellnessTaskCategory.evening,
                  tasks: _eveningTasks,
                ),
                if (_completedTasks.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  _buildCompletedTasksSection(),
                ],
                const SizedBox(height: 40),
                _buildQuote(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(theme.brightness == Brightness.dark ? 0.5 : 0.2),
            spreadRadius: 1,
            blurRadius: 10,
          ),
        ],
      ),
      child: Text(
        'Your personalized daily mental-wellness roadmap.',
        style: TextStyle(
          color: colorScheme.onPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final completionPercent = (_summary.completionRatio * 100).round();
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(theme.brightness == Brightness.dark ? 0.3 : 0.1),
            spreadRadius: 1,
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progress Overview',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'You have completed $completionPercent% of your tasks (${_summary.completed}/${_summary.total}).',
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: _summary.completionRatio,
              backgroundColor: colorScheme.primary.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskSection({
    required WellnessTaskCategory category,
    required List<WellnessTaskItem> tasks,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Only show active (non-completed) tasks in these sections
    final activeTasks = tasks.where((t) => !t.isCompleted).toList();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          category.displayLabel,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        if (activeTasks.isEmpty)
          _buildEmptyState(category)
        else
          ...activeTasks.map(_buildTaskCard),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Task'),
            onPressed: () => _promptAddTask(category),
          ),
        ),
      ],
    );
  }
  
  Widget _buildCompletedTasksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Completed Tasks',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 16),
        ..._completedTasks.map(_buildCompletedTaskCard),
      ],
    );
  }

  Widget _buildTaskCard(WellnessTaskItem task) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUpdating = _updatingTaskIds.contains(task.id);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(theme.brightness == Brightness.dark ? 0.3 : 0.1),
              spreadRadius: 1,
              blurRadius: 5,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (isUpdating)
                SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                  onPressed: () => _toggleTask(task),
                  child: const Text('Mark Done'),
                ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') {
                    _confirmDeleteTask(task);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
                icon: const Icon(Icons.more_vert),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildCompletedTaskCard(WellnessTaskItem task) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUpdating = _updatingTaskIds.contains(task.id);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark 
              ? colorScheme.surface.withOpacity(0.5)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withOpacity(0.12)
                : Colors.grey[300]!,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                Icons.check_circle,
                color: Colors.green[600],
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface.withOpacity(0.6),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (isUpdating)
                SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                )
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.onSurface.withOpacity(0.7),
                    side: BorderSide(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white.withOpacity(0.12)
                          : Colors.grey[400]!,
                    ),
                  ),
                  onPressed: () => _toggleTask(task),
                  child: const Text('Undo'),
                ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') {
                    _confirmDeleteTask(task);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
                icon: const Icon(Icons.more_vert),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(WellnessTaskCategory category) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? Colors.white.withOpacity(0.12)
              : const Color(0xFFE2D8F5),
        ),
      ),
      child: Text(
        'No tasks yet. Tap "Add Task" to start building your ${category == WellnessTaskCategory.daily ? 'daily routine' : 'evening reflection'}',
        style: TextStyle(
          fontSize: 14,
          color: colorScheme.onSurface.withOpacity(0.6),
        ),
      ),
    );
  }

  Widget _buildQuote() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(theme.brightness == Brightness.dark ? 0.3 : 0.1),
            spreadRadius: 1,
            blurRadius: 10,
          ),
        ],
      ),
      child: Text(
        '"Consistency builds calm."',
        style: TextStyle(
          fontSize: 18,
          fontStyle: FontStyle.italic,
          color: colorScheme.onSurface.withOpacity(0.7),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}


