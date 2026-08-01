import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:forecast_app/models/goal_model.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/supabase_service.dart';

/// GoalService — Manages financial goals (Cofres) via Supabase PostgreSQL
class GoalService extends ChangeNotifier {
  AuthService? _authService;
  List<Goal> _goals = [];
  bool _isLoading = false;
  String? _lastError;

  List<Goal> get goals => _goals;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  double get totalSaved =>
      _goals.fold(0.0, (sum, g) => sum + g.currentAmount);

  double get totalTarget =>
      _goals.fold(0.0, (sum, g) => sum + g.targetAmount);

  void updateAuth(AuthService auth) {
    _authService = auth;
    if (auth.isAuthenticated && !auth.isGuest) {
      loadGoals();
    }
  }

  // ── Supabase serialization ──────────────────────────────────────────────

  Goal _fromRow(Map<String, dynamic> row) {
    return Goal(
      id: row['id'] as String,
      title: row['title'] as String,
      targetAmount: (row['target_amount'] as num).toDouble(),
      currentAmount: (row['current_amount'] as num).toDouble(),
      color: Color((row['color'] as int?) ?? 0xFF6C63FF),
      icon: row['icon'] as String?,
      deadline: row['deadline'] != null
          ? DateTime.tryParse(row['deadline'] as String)
          : null,
    );
  }

  Map<String, dynamic> _toRow(Goal g) {
    return {
      'user_id': _authService!.userId,
      'title': g.title,
      'target_amount': g.targetAmount,
      'current_amount': g.currentAmount,
      'color': g.color.value,
      'icon': g.icon,
      'deadline': g.deadline?.toIso8601String().split('T').first,
    };
  }

  // ── CRUD ────────────────────────────────────────────────────────────────

  /// Load all goals for the current user
  Future<void> loadGoals() async {
    final userId = _authService?.userId;
    if (userId == null || userId == 'guest_local') {
      _goals = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      final rows = await SupabaseService.client
          .from('goals')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: true);

      _goals = (rows as List).map((r) => _fromRow(r)).toList();
      debugPrint('✅ Loaded ${_goals.length} goals');
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Load goals error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Add a new goal
  Future<bool> addGoal(Goal goal) async {
    if (_authService?.userId == null) return false;

    try {
      final row = await SupabaseService.client
          .from('goals')
          .insert(_toRow(goal))
          .select()
          .single();

      _goals.add(_fromRow(row));
      notifyListeners();
      debugPrint('✅ Goal added: ${row['id']}');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Add goal error: $e');
      return false;
    }
  }

  /// Update an existing goal (title, target, etc.)
  Future<bool> updateGoal(Goal goal) async {
    if (_authService?.userId == null) return false;

    try {
      await SupabaseService.client
          .from('goals')
          .update(_toRow(goal))
          .eq('id', goal.id);

      final idx = _goals.indexWhere((g) => g.id == goal.id);
      if (idx != -1) _goals[idx] = goal;
      notifyListeners();
      debugPrint('✅ Goal updated: ${goal.id}');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Update goal error: $e');
      return false;
    }
  }

  /// Deposit an amount into a goal
  Future<bool> deposit(String goalId, double amount) async {
    final goal = _goals.firstWhere((g) => g.id == goalId,
        orElse: () => throw Exception('Goal not found'));

    final newAmount =
        (goal.currentAmount + amount).clamp(0.0, goal.targetAmount);
    return updateGoal(goal.copyWith(currentAmount: newAmount));
  }

  /// Delete a goal
  Future<bool> deleteGoal(String goalId) async {
    if (_authService?.userId == null) return false;

    try {
      await SupabaseService.client
          .from('goals')
          .delete()
          .eq('id', goalId);

      _goals.removeWhere((g) => g.id == goalId);
      notifyListeners();
      debugPrint('✅ Goal deleted: $goalId');
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Delete goal error: $e');
      return false;
    }
  }

  /// Clear local state (called on logout)
  void clear() {
    _goals = [];
    notifyListeners();
  }
}
