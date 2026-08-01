import 'package:flutter/foundation.dart';
import 'package:forecast_app/services/supabase_service.dart';

/// AdminService - User Management via Supabase (Admin Only)
class AdminService extends ChangeNotifier {
  List<AdminUser> _users = [];
  bool _isLoading = false;
  int _premiumCount = 0;
  int _duoCount = 0;
  int _newTodayCount = 0;

  List<AdminUser> get users => _users;
  bool get isLoading => _isLoading;
  int get premiumCount => _premiumCount;
  int get duoCount => _duoCount;
  int get newTodayCount => _newTodayCount;

  /// Fetch all users from Supabase
  Future<void> fetchUsers() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await SupabaseService.client
          .from('profiles')
          .select()
          .order('created_at', ascending: false);

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      _users = [];
      _premiumCount = 0;
      _duoCount = 0;
      _newTodayCount = 0;

      for (final row in response as List) {
        final user = AdminUser.fromSupabase(row);
        _users.add(user);

        if (user.isPremium) _premiumCount++;
        if (user.familyId != null) _duoCount++;
        if (user.createdAt.isAfter(today)) _newTodayCount++;
      }

      debugPrint('✅ Loaded ${_users.length} users');
    } catch (e) {
      debugPrint('❌ Fetch users error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Update user premium status
  Future<bool> updateUserPremium(String id, bool isPremium, DateTime? expiry) async {
    try {
      await SupabaseService.client
          .from('profiles')
          .update({
            'is_premium': isPremium,
            'premium_expiry': expiry?.toIso8601String(),
          })
          .eq('id', id);

      // Update local
      final index = _users.indexWhere((u) => u.id == id);
      if (index != -1) {
        _users[index] = _users[index].copyWith(
          isPremium: isPremium,
          premiumExpiry: expiry,
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      debugPrint('❌ Update premium error: $e');
      return false;
    }
  }

  /// Ban/Unban user
  Future<bool> toggleBan(String id, bool isBanned) async {
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'is_banned': isBanned})
          .eq('id', id);

      final index = _users.indexWhere((u) => u.id == id);
      if (index != -1) {
        _users[index] = _users[index].copyWith(isBanned: isBanned);
        notifyListeners();
      }

      return true;
    } catch (e) {
      debugPrint('❌ Toggle ban error: $e');
      return false;
    }
  }
}

/// AdminUser Model
class AdminUser {
  final String id;
  final String email;
  final bool isPremium;
  final DateTime? premiumExpiry;
  final bool isBanned;
  final String? familyId;
  final DateTime createdAt;

  AdminUser({
    required this.id,
    required this.email,
    required this.isPremium,
    this.premiumExpiry,
    required this.isBanned,
    this.familyId,
    required this.createdAt,
  });

  factory AdminUser.fromSupabase(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] ?? '',
      email: json['email'] ?? 'No email',
      isPremium: json['is_premium'] ?? false,
      premiumExpiry: json['premium_expiry'] != null 
          ? DateTime.tryParse(json['premium_expiry']) 
          : null,
      isBanned: json['is_banned'] ?? false,
      familyId: json['family_id'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    );
  }

  AdminUser copyWith({
    bool? isPremium,
    DateTime? premiumExpiry,
    bool? isBanned,
  }) {
    return AdminUser(
      id: id,
      email: email,
      isPremium: isPremium ?? this.isPremium,
      premiumExpiry: premiumExpiry ?? this.premiumExpiry,
      isBanned: isBanned ?? this.isBanned,
      familyId: familyId,
      createdAt: createdAt,
    );
  }
}
