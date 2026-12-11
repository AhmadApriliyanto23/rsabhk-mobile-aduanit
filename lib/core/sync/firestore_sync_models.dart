import 'package:flutter/material.dart';

/// Konfigurasi global aplikasi dari Cloud Firestore (`app_config/mobile`)
/// yang di-cache di `SharedPreferences`.
class MobileAppConfig {
  const MobileAppConfig({
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.minAppVersion = '1.0.0',
    this.announcementText = '',
    this.featureFlags = const <String, bool>{},
    this.updatedAt,
  });

  final bool maintenanceMode;
  final String maintenanceMessage;
  final String minAppVersion;
  final String announcementText;
  final Map<String, bool> featureFlags;
  final DateTime? updatedAt;

  bool isFeatureEnabled(String key, {bool defaultValue = false}) {
    return featureFlags[key] ?? defaultValue;
  }

  factory MobileAppConfig.fromJson(Map<String, dynamic> map) {
    final rawFlags = map['feature_flags'];
    final flags = <String, bool>{};
    if (rawFlags is Map) {
      for (final entry in rawFlags.entries) {
        flags[entry.key.toString()] = entry.value == true;
      }
    }
    return MobileAppConfig(
      maintenanceMode: map['maintenance_mode'] == true,
      maintenanceMessage: map['maintenance_message']?.toString() ?? '',
      minAppVersion: map['min_app_version']?.toString().isNotEmpty == true
          ? map['min_app_version'].toString()
          : '1.0.0',
      announcementText: map['announcement_text']?.toString() ?? '',
      featureFlags: flags,
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'maintenance_mode': maintenanceMode,
        'maintenance_message': maintenanceMessage,
        'min_app_version': minAppVersion,
        'announcement_text': announcementText,
        'feature_flags': featureFlags,
        if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
      };
}

/// Preferensi per-user dari Cloud Firestore (`user_preferences/{userId}`)
/// yang di-cache di `SharedPreferences` dan dibersihkan saat logout.
class UserPreferencesData {
  const UserPreferencesData({
    this.themeModeName = 'system',
    this.defaultUnitKerja = '',
    this.lastTicketFilter = 'all',
    this.notificationsEnabled = true,
    this.updatedAt,
  });

  final String themeModeName;
  final String defaultUnitKerja;
  final String lastTicketFilter;
  final bool notificationsEnabled;
  final DateTime? updatedAt;

  ThemeMode get themeMode {
    switch (themeModeName) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  UserPreferencesData copyWith({
    String? themeModeName,
    String? defaultUnitKerja,
    String? lastTicketFilter,
    bool? notificationsEnabled,
    DateTime? updatedAt,
  }) {
    return UserPreferencesData(
      themeModeName: themeModeName ?? this.themeModeName,
      defaultUnitKerja: defaultUnitKerja ?? this.defaultUnitKerja,
      lastTicketFilter: lastTicketFilter ?? this.lastTicketFilter,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserPreferencesData.fromJson(Map<String, dynamic> map) {
    final mode = map['theme_mode']?.toString() ?? 'system';
    return UserPreferencesData(
      themeModeName: (mode == 'light' || mode == 'dark') ? mode : 'system',
      defaultUnitKerja: map['default_unit_kerja']?.toString() ?? '',
      lastTicketFilter: map['last_ticket_filter']?.toString().isNotEmpty == true
          ? map['last_ticket_filter'].toString()
          : 'all',
      notificationsEnabled: map['notifications_enabled'] != false,
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'theme_mode': themeModeName,
        'default_unit_kerja': defaultUnitKerja,
        'last_ticket_filter': lastTicketFilter,
        'notifications_enabled': notificationsEnabled,
        'schema_version': 1,
        'updated_at': (updatedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
      };
}

/// Snapshot metadata operasional ringan (`live_meta/helpdesk_summary`).
class LiveHelpdeskMeta {
  const LiveHelpdeskMeta({
    this.onDutyCount = 0,
    this.activeAnnouncement = '',
    this.updatedAt,
  });

  final int onDutyCount;
  final String activeAnnouncement;
  final DateTime? updatedAt;

  factory LiveHelpdeskMeta.fromJson(Map<String, dynamic> map) {
    return LiveHelpdeskMeta(
      onDutyCount: (map['on_duty_count'] as num?)?.toInt() ?? 0,
      activeAnnouncement: map['active_announcement']?.toString() ?? '',
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'on_duty_count': onDutyCount,
        'active_announcement': activeAnnouncement,
        if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
      };
}

DateTime? _parseDate(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw.toUtc();
  if (raw is String && raw.isNotEmpty) {
    return DateTime.tryParse(raw)?.toUtc();
  }
  return null;
}
