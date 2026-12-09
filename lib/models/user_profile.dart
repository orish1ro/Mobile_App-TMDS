enum AppModuleKey {
  dashboard('dashboard', 'Dashboard'),
  bookings('bookings', 'Bookings'),
  payments('payments', 'Payments'),
  archives('archives', 'Archives'),
  employees('employees', 'Employees'),
  materials('materials', 'Material Records'),
  reports('reports', 'Reports'),
  services('services', 'Service Catalog');

  const AppModuleKey(this.key, this.label);

  final String key;
  final String label;

  static AppModuleKey? fromKey(String? raw) {
    if (raw == null) return null;
    final norm = raw.trim().toLowerCase();
    for (final value in AppModuleKey.values) {
      if (value.key == norm) return value;
    }
    return null;
  }
}

enum AccessLevel {
  none('none', 'None'),
  view('view', 'View'),
  edit('edit', 'Edit');

  const AccessLevel(this.key, this.label);

  final String key;
  final String label;

  static AccessLevel fromKey(String? raw) {
    if (raw == null) return AccessLevel.none;
    final norm = raw.trim().toLowerCase();
    for (final value in AccessLevel.values) {
      if (value.key == norm) return value;
    }
    return AccessLevel.none;
  }
}

enum UserRole {
  admin('admin', 'Admin'),
  staff('staff', 'Staff');

  const UserRole(this.key, this.label);

  final String key;
  final String label;

  static UserRole fromKey(String? raw) {
    if (raw == null) return UserRole.staff;
    return raw.trim().toLowerCase() == 'admin'
        ? UserRole.admin
        : UserRole.staff;
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.active,
    this.permissions = const {},
    this.createdAt,
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final bool active;
  final Map<AppModuleKey, AccessLevel> permissions;
  final DateTime? createdAt;

  bool get isAdmin => role == UserRole.admin && active;

  AccessLevel levelFor(AppModuleKey module) {
    if (!active) return AccessLevel.none;
    if (role == UserRole.admin) return AccessLevel.edit;
    return permissions[module] ?? AccessLevel.none;
  }

  bool canView(AppModuleKey module) {
    if (!active) return false;
    if (role == UserRole.admin) return true;
    final level = permissions[module] ?? AccessLevel.none;
    return level == AccessLevel.view || level == AccessLevel.edit;
  }

  bool canEdit(AppModuleKey module) {
    if (!active) return false;
    if (role == UserRole.admin) return true;
    return permissions[module] == AccessLevel.edit;
  }

  UserProfile copyWith({
    String? id,
    String? email,
    String? displayName,
    UserRole? role,
    bool? active,
    Map<AppModuleKey, AccessLevel>? permissions,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      active: active ?? this.active,
      permissions: permissions ?? this.permissions,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'email': email,
    'display_name': displayName,
    'role': role.key,
    'active': active,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
  };

  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    List<Map<String, dynamic>>? permissionRows,
  }) {
    final parsedPerms = <AppModuleKey, AccessLevel>{};

    if (permissionRows != null) {
      for (final row in permissionRows) {
        final mod = AppModuleKey.fromKey(row['module']?.toString());
        if (mod != null) {
          parsedPerms[mod] = AccessLevel.fromKey(row['level']?.toString());
        }
      }
    } else if (map['permissions'] is Map) {
      final rawMap = map['permissions'] as Map;
      rawMap.forEach((k, v) {
        final mod = AppModuleKey.fromKey(k?.toString());
        if (mod != null) {
          parsedPerms[mod] = AccessLevel.fromKey(v?.toString());
        }
      });
    }

    return UserProfile(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      displayName: map['display_name']?.toString() ?? '',
      role: UserRole.fromKey(map['role']?.toString()),
      active: map['active'] as bool? ?? true,
      permissions: Map.unmodifiable(parsedPerms),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}
