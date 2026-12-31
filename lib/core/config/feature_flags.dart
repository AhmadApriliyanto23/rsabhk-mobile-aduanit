/// Centralized feature flags untuk fitur yang endpoint-nya belum tersedia di
/// server staging (`172.16.111.205:8002/api/v1`).
///
/// Seluruh flag dapat diaktifkan kembali kapan saja lewat `--dart-define`
/// (mis. `--dart-define=ENABLE_QR_FEATURES=true`) atau dengan mengubah nilai
/// default di sini ketika backend sudah merilis endpoint terkait.
class FeatureFlags {
  FeatureFlags._();

  /// `GET/POST /notifications/*`
  static const bool enableNotifications = bool.fromEnvironment(
    'ENABLE_NOTIFICATIONS',
    defaultValue: false,
  );

  /// `POST/DELETE /fcm-token` (registrasi token push notification FCM ke Laravel)
  static const bool enableFcmTokenSync = bool.fromEnvironment(
    'ENABLE_FCM_TOKEN_SYNC',
    defaultValue: false,
  );

  /// `GET/POST /qr/*` & `POST /admin/on-duty`
  static const bool enableQrFeatures = bool.fromEnvironment(
    'ENABLE_QR_FEATURES',
    defaultValue: false,
  );

  /// `GET /announcements/active` & `/admin/announcements/*`
  static const bool enableAnnouncements = bool.fromEnvironment(
    'ENABLE_ANNOUNCEMENTS',
    defaultValue: false,
  );

  /// `GET /admin/sla-alerts`
  static const bool enableSlaAlerts = bool.fromEnvironment(
    'ENABLE_SLA_ALERTS',
    defaultValue: false,
  );

  /// `GET /admin/teknisi-shift`
  static const bool enableTeknisiShift = bool.fromEnvironment(
    'ENABLE_TEKNISI_SHIFT',
    defaultValue: false,
  );

  /// `GET /admin/audit-logs`
  static const bool enableAuditLogs = bool.fromEnvironment(
    'ENABLE_AUDIT_LOGS',
    defaultValue: false,
  );

  /// `POST /admin/komplain/import`
  static const bool enableImportKomplainExcel = bool.fromEnvironment(
    'ENABLE_IMPORT_KOMPLAIN_EXCEL',
    defaultValue: false,
  );

  /// `PUT /admin/komplain/{ticketNo}`
  static const bool enableAdminEditKomplain = bool.fromEnvironment(
    'ENABLE_ADMIN_EDIT_KOMPLAIN',
    defaultValue: false,
  );

  /// `PATCH /admin/users/{id}/toggle-active` & `POST /admin/users/{id}/reset-password`
  static const bool enableUserMutations = bool.fromEnvironment(
    'ENABLE_USER_MUTATIONS',
    defaultValue: false,
  );

  /// `POST /komplain/{ticketNo}/buka-ulang`
  static const bool enableReopenKomplain = bool.fromEnvironment(
    'ENABLE_REOPEN_KOMPLAIN',
    defaultValue: false,
  );

  /// `GET /komplain/{ticketNo}/catatan-txt`
  static const bool enablePendingNoteTxt = bool.fromEnvironment(
    'ENABLE_PENDING_NOTE_TXT',
    defaultValue: false,
  );
}
