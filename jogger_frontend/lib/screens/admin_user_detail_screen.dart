import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/activity.dart';
import '../models/badge_model.dart';
import '../models/chart_data.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import 'run_map_screen.dart';

class AdminUserDetailScreen extends StatefulWidget {
  final User user;

  const AdminUserDetailScreen({super.key, required this.user});

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  final ApiService _apiService = ApiService();
  late User _user;
  List<Activity> _activities = [];
  List<ChartData> _stats = [];
  List<BadgeModel> _badges = [];
  bool _isLoading = true;
  bool _didChange = false;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _apiService.getActivities(_user.id),
        _apiService.getStats(_user.id),
        _apiService.getBadges(_user.id),
      ]);

      final activities = results[0] as List<Activity>;
      activities.sort((a, b) => b.date.compareTo(a.date));

      if (mounted) {
        setState(() {
          _activities = activities;
          _stats = results[1] as List<ChartData>;
          _badges = results[2] as List<BadgeModel>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error loading user data: $e")));
      }
    }
  }

  Future<void> _editUser() async {
    final emailController = TextEditingController(text: _user.email);
    final weightController = TextEditingController(
      text: _user.weight != null ? _user.weight.toString() : '',
    );

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Edit ${_user.username}"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email"),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: weightController,
                decoration: const InputDecoration(
                  labelText: "Weight (kg, optional)",
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final email = emailController.text.trim();
              final weightText = weightController.text.trim();
              final weight = weightText.isEmpty
                  ? null
                  : double.tryParse(weightText);

              if (email.isEmpty ||
                  (weightText.isNotEmpty && (weight == null || weight <= 0))) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text("Enter a valid email/weight")),
                );
                return;
              }

              final ok = await _apiService.updateProfile(
                _user.id,
                email,
                weight,
              );
              if (!ctx.mounted) return;
              if (ok) {
                Navigator.pop(ctx);
                setState(() {
                  _didChange = true;
                  _user = User(
                    id: _user.id,
                    username: _user.username,
                    email: email,
                    role: _user.role,
                    dateJoined: _user.dateJoined,
                    weight: weight ?? _user.weight,
                  );
                });
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("User updated")),
                  );
                }
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text("Failed to update user")),
                );
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );

    emailController.dispose();
    weightController.dispose();
  }

  Future<void> _deleteUser() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Delete ${_user.username}?"),
        content: const Text(
          "This permanently deletes this account and all their activities, badges, and follows.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _apiService.deleteAccount(_user.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Deleted ${_user.username}")),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to delete user: $e")));
      }
    }
  }

  Future<void> _downloadReport() async {
    final urlString = await _apiService.getReportUrl(_user.id);
    final uri = Uri.parse(urlString);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not launch PDF report")),
        );
      }
    }
  }

  Future<void> _markBadgesSeen() async {
    await _apiService.markBadgesAsSeen(_user.id);
    _loadDetails();
  }

  Future<void> _addActivity() async {
    final distanceController = TextEditingController();
    final durationController = TextEditingController();
    final routeController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text("Add Run for ${_user.username}"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: distanceController,
                  decoration: const InputDecoration(labelText: "Distance (km)"),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: durationController,
                  decoration: const InputDecoration(
                    labelText: "Duration (min)",
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: routeController,
                  decoration: const InputDecoration(labelText: "Route Name"),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}",
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: const Text("Change"),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final dist = double.tryParse(distanceController.text.trim());
                final durMin = int.tryParse(durationController.text.trim());
                if (dist == null || dist <= 0 || durMin == null || durMin <= 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text("Enter positive distance and duration"),
                    ),
                  );
                  return;
                }

                try {
                  final route = routeController.text.trim().isEmpty
                      ? null
                      : routeController.text.trim();
                  await _apiService.addActivity(
                    _user.id,
                    dist,
                    durMin * 60,
                    selectedDate,
                    route,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadDetails();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(
                      ctx,
                    ).showSnackBar(SnackBar(content: Text("Error: $e")));
                  }
                }
              },
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );

    distanceController.dispose();
    durationController.dispose();
    routeController.dispose();
  }

  Future<void> _editActivity(Activity activity) async {
    final distanceController = TextEditingController(
      text: activity.distanceKm.toString(),
    );
    final durationController = TextEditingController(
      text: (activity.durationSec / 60).toStringAsFixed(0),
    );
    final routeController = TextEditingController(text: activity.route ?? '');
    DateTime selectedDate = activity.date;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Edit Activity"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: distanceController,
                  decoration: const InputDecoration(labelText: "Distance (km)"),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: durationController,
                  decoration: const InputDecoration(
                    labelText: "Duration (min)",
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: routeController,
                  decoration: const InputDecoration(labelText: "Route Name"),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}",
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: const Text("Change"),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final dist = double.tryParse(distanceController.text.trim());
                final durMin = int.tryParse(durationController.text.trim());
                if (dist == null || dist <= 0 || durMin == null || durMin <= 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text("Enter positive distance and duration"),
                    ),
                  );
                  return;
                }

                try {
                  await _apiService.updateActivity(
                    activity.id,
                    dist,
                    durMin * 60,
                    routeController.text.trim(),
                    date: selectedDate,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadDetails();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(
                      ctx,
                    ).showSnackBar(SnackBar(content: Text("Error: $e")));
                  }
                }
              },
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );

    distanceController.dispose();
    durationController.dispose();
    routeController.dispose();
  }

  Future<void> _deleteActivity(Activity activity) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Activity?"),
        content: const Text("This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _apiService.deleteActivity(activity.id);
      _loadDetails();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnseenBadges = _badges.any((b) => !b.isSeen);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _didChange);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_user.username),
          backgroundColor: Colors.redAccent,
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: "Edit User",
              onPressed: _editUser,
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: "Download PDF Report",
              onPressed: _downloadReport,
            ),
            IconButton(
              icon: const Icon(Icons.delete_forever),
              tooltip: "Delete User",
              onPressed: _deleteUser,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadDetails,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _user.role == 'ADMIN'
                                      ? Colors.red
                                      : Colors.blue,
                                  child: Icon(
                                    _user.role == 'ADMIN'
                                        ? Icons.security
                                        : Icons.person,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _user.username,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(_user.email),
                                      Text(
                                        "Joined: ${DateFormat('MMM dd, yyyy').format(_user.dateJoined)}",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Chip(
                                  label: Text(_user.role),
                                  backgroundColor: _user.role == 'ADMIN'
                                      ? Colors.red.shade100
                                      : Colors.blue.shade50,
                                ),
                              ],
                            ),
                            if (_stats.isNotEmpty) ...[
                              const Divider(height: 24),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: _stats
                                    .map(
                                      (s) => Column(
                                        children: [
                                          Text(
                                            s.label == "Total km"
                                                ? "${s.value.toStringAsFixed(1)} km"
                                                : s.label == "Total time"
                                                ? "${s.value.toInt()} min"
                                                : "${s.value.toInt()}",
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue,
                                            ),
                                          ),
                                          Text(
                                            s.label,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Badges (${_badges.length})",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (hasUnseenBadges)
                          TextButton(
                            onPressed: _markBadgesSeen,
                            child: const Text("Mark All Seen"),
                          ),
                      ],
                    ),
                    if (_badges.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          "No badges earned yet.",
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _badges
                            .map(
                              (b) => Chip(
                                avatar: const Icon(
                                  Icons.emoji_events,
                                  color: Colors.amber,
                                  size: 18,
                                ),
                                label: Text(b.title),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Activities (${_activities.length})",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _addActivity,
                          icon: const Icon(Icons.add),
                          label: const Text("Add Run"),
                        ),
                      ],
                    ),
                    if (_activities.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          "No runs recorded for this user.",
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    else
                      ..._activities.map((activity) {
                        final formattedDate = DateFormat(
                          'MMM dd, yyyy',
                        ).format(activity.date);
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            onTap: activity.hasRouteMap
                                ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          RunMapScreen(activity: activity),
                                    ),
                                  )
                                : null,
                            leading: CircleAvatar(
                              backgroundColor: activity.hasRouteMap
                                  ? Colors.green.shade50
                                  : Colors.blue.shade50,
                              child: Icon(
                                activity.hasRouteMap
                                    ? Icons.map
                                    : Icons.directions_run,
                                color: activity.hasRouteMap
                                    ? Colors.green
                                    : Colors.blue,
                              ),
                            ),
                            title: Text(
                              activity.route ?? "Run",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              "${activity.distanceKm} km • ${activity.durationSec ~/ 60} min • ${activity.calories} kcal\n$formattedDate",
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 20,
                                    color: Colors.grey,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _editActivity(activity),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    size: 20,
                                    color: Colors.redAccent,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _deleteActivity(activity),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),
    );
  }
}
