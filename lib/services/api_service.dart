// ============================================================
//  api_service.dart
//  Clean Architecture Facade terpusat (100% backwards-compatible)
//  yang mendelegasikan seluruh operasi ke 7 Domain Repository:
//    - AuthRepository            (features/auth/data)
//    - TicketRepository          (features/komplain/data)
//    - TechnicianRepository      (features/teknisi/data)
//    - QrRepository              (features/qr/data)
//    - AdminRepository           (features/admin/data)
//    - AdminMonitoringRepository (features/admin/data)
//    - NotificationRepository    (features/notifications/data)
// ============================================================

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show VoidCallback;

import '../core/network/api_client.dart';
import '../features/admin/data/admin_monitoring_repository.dart';
import '../features/admin/data/admin_repository.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/komplain/data/ticket_repository.dart';
import '../features/notifications/data/notification_repository.dart';
import '../features/qr/data/qr_repository.dart';
import '../features/teknisi/data/technician_repository.dart';

export '../core/network/api_client.dart';
export '../features/admin/data/admin_monitoring_repository.dart';
export '../features/admin/data/admin_repository.dart';
export '../features/auth/data/auth_repository.dart';
export '../features/komplain/data/ticket_repository.dart';
export '../features/notifications/data/notification_repository.dart';
export '../features/qr/data/qr_repository.dart';
export '../features/teknisi/data/technician_repository.dart';

class ApiService {
  ApiService({MobileApiClient? apiClient}) {
    _api = apiClient ??
        MobileApiClient(
          tokenProvider: () => _authToken,
          onUnauthorized: () => onUnauthorized?.call(),
        );
    auth = AuthRepository(_api);
    tickets = TicketRepository(_api);
    technician = TechnicianRepository(_api);
    qr = QrRepository(_api);
    admin = AdminRepository(_api);
    monitoring = AdminMonitoringRepository(_api);
    notifications = NotificationRepository(_api);
  }

  // Tidak ada singleton `ApiService.instance`: ambil lewat
  // `ref.read(apiServiceProvider)` agar token & 401 hanya punya satu sumber
  // (authSessionProvider) dan facade ini bisa di-override di test.

  String? _authToken;
  VoidCallback? onUnauthorized;

  String? get authToken => _authToken;

  void setAuthToken(String? token) {
    final normalized = token?.trim();
    _authToken = (normalized == null || normalized.isEmpty) ? null : normalized;
  }

  late final MobileApiClient _api;
  late final AuthRepository auth;
  late final TicketRepository tickets;
  late final TechnicianRepository technician;
  late final QrRepository qr;
  late final AdminRepository admin;
  late final AdminMonitoringRepository monitoring;
  late final NotificationRepository notifications;

  // ----------------------------------------------------------------
  // HEALTH
  // ----------------------------------------------------------------
  Future<bool> ping() async {
    await _api.get('master/status-komplain');
    return true;
  }

  // ----------------------------------------------------------------
  // TICKETS (OPTIONS, DASHBOARD, PERMINTAAN, KOMPLAIN, RATING)
  // ----------------------------------------------------------------
  Future<FormOptions> getOptions({bool forceRefresh = false}) =>
      tickets.getOptions(forceRefresh: forceRefresh);

  Future<List<Map<String, dynamic>>> getMasterUnitKerja() =>
      tickets.getMasterUnitKerja();

  Future<List<Map<String, dynamic>>> getMasterUnitKerjaPermintaan() =>
      tickets.getMasterUnitKerjaPermintaan();

  Future<List<Map<String, dynamic>>> getMasterRuangan() =>
      tickets.getMasterRuangan();

  Future<List<String>> getRuanganByUnit(String unit) =>
      tickets.getRuanganByUnit(unit);

  Future<List<String>> getPegawaiByUnit(String unit) =>
      tickets.getPegawaiByUnit(unit);

  Future<List<Map<String, dynamic>>> getMasterTeknisi() =>
      tickets.getMasterTeknisi();

  Future<List<Map<String, dynamic>>> getStatusKomplain() =>
      tickets.getStatusKomplain();

  Future<List<Map<String, dynamic>>> getStatusPermintaan() =>
      tickets.getStatusPermintaan();

  Future<DashboardData> getDashboard({
    String? tanggalAwal,
    String? tanggalAkhir,
    int? userId,
    String? accountName,
    String? accountPhone,
    String? accountEmail,
    String? accountUsername,
  }) =>
      tickets.getDashboard(
        tanggalAwal: tanggalAwal,
        tanggalAkhir: tanggalAkhir,
        userId: userId,
        accountName: accountName,
        accountPhone: accountPhone,
        accountEmail: accountEmail,
        accountUsername: accountUsername,
      );

  Future<List<Map<String, dynamic>>> getActiveAnnouncements() =>
      tickets.getActiveAnnouncements();

  Future<List<Map<String, dynamic>>> getPublicAplikasi({String? search}) =>
      tickets.getPublicAplikasi(search: search);

  Future<TicketResult> submitPermintaan({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
  }) =>
      tickets.submitPermintaan(
        unitKerja: unitKerja,
        unitKerjaLainnya: unitKerjaLainnya,
        permintaan: permintaan,
        pic: pic,
        email: email,
        noTelpon: noTelpon,
        keterangan: keterangan,
      );

  Future<TicketResult> submitPermintaanWithFiles({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
    required List<PlatformFile> files,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) =>
      tickets.submitPermintaanWithFiles(
        unitKerja: unitKerja,
        unitKerjaLainnya: unitKerjaLainnya,
        permintaan: permintaan,
        pic: pic,
        email: email,
        noTelpon: noTelpon,
        keterangan: keterangan,
        files: files,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );

  Future<TicketDetail> getPermintaanStatus(String ticketNo) =>
      tickets.getPermintaanStatus(ticketNo);

  Future<TicketResult> submitKomplainInternal({
    required String unitKerjaInternal,
    required String picInternal,
    required String permintaan,
    required String noTelepon,
    String? extension,
    String? ruangan,
    String? qrPayload,
    required String kerusakan,
    required String keterangan,
  }) =>
      tickets.submitKomplainInternal(
        unitKerjaInternal: unitKerjaInternal,
        picInternal: picInternal,
        permintaan: permintaan,
        noTelepon: noTelepon,
        extension: extension,
        ruangan: ruangan,
        qrPayload: qrPayload,
        kerusakan: kerusakan,
        keterangan: keterangan,
      );

  Future<TicketResult> submitKomplainEksternal({
    required String lokasiExternal,
    String? unitExternal,
    required String picEksternal,
    required String permintaan,
    required String noTelepon,
    String? extension,
    String? ruangan,
    String? qrPayload,
    required String kerusakan,
    required String keterangan,
  }) =>
      tickets.submitKomplainEksternal(
        lokasiExternal: lokasiExternal,
        unitExternal: unitExternal,
        picEksternal: picEksternal,
        permintaan: permintaan,
        noTelepon: noTelepon,
        extension: extension,
        ruangan: ruangan,
        qrPayload: qrPayload,
        kerusakan: kerusakan,
        keterangan: keterangan,
      );

  Future<KomplainListResult> getKomplainList({
    String? search,
    int? statusId,
    String? kategori,
    String? tab,
    String? unitKerja,
    String? tanggalAwal,
    String? tanggalAkhir,
    int page = 1,
    int perPage = 15,
  }) =>
      tickets.getKomplainList(
        search: search,
        statusId: statusId,
        kategori: kategori,
        tab: tab,
        unitKerja: unitKerja,
        tanggalAwal: tanggalAwal,
        tanggalAkhir: tanggalAkhir,
        page: page,
        perPage: perPage,
      );

  Future<TicketDetail> getKomplainStatus(String ticketNo) =>
      tickets.getKomplainStatus(ticketNo);

  Future<String> getKeteranganKomplain(String ticketNo, {Object? id}) =>
      tickets.getKeteranganKomplain(ticketNo, id: id);

  Future<bool> submitUlasan({
    required String ticketNo,
    Object? komplainId,
    required int rating,
    required String ulasanKategori,
    List<String>? ulasanKategoris,
    String? ulasan,
  }) =>
      tickets.submitUlasan(
        ticketNo: ticketNo,
        komplainId: komplainId,
        rating: rating,
        ulasanKategori: ulasanKategori,
        ulasanKategoris: ulasanKategoris,
        ulasan: ulasan,
      );

  Future<Map<String, dynamic>> userCompleteKomplain({
    required String ticketNo,
    Object? komplainId,
    required String validasiNohp,
    required String keteranganSelesai,
  }) =>
      tickets.userCompleteKomplain(
        ticketNo: ticketNo,
        komplainId: komplainId,
        validasiNohp: validasiNohp,
        keteranganSelesai: keteranganSelesai,
      );

  Future<Map<String, dynamic>> userCancelKomplain({
    required String ticketNo,
    Object? komplainId,
    required String validasiNohp,
    required String keteranganBatal,
  }) =>
      tickets.userCancelKomplain(
        ticketNo: ticketNo,
        komplainId: komplainId,
        validasiNohp: validasiNohp,
        keteranganBatal: keteranganBatal,
      );

  Future<Map<String, dynamic>> userCancelPermintaan({
    required String ticketNo,
    Object? permintaanId,
    required String validasiNohp,
    required String keterangan,
  }) =>
      tickets.userCancelPermintaan(
        ticketNo: ticketNo,
        permintaanId: permintaanId,
        validasiNohp: validasiNohp,
        keterangan: keterangan,
      );

  Future<MyTicketsResult> getMyTickets({
    String? statusId,
    int page = 1,
    int? userId,
    String? accountName,
    String? accountPhone,
    String? accountEmail,
    String? accountUsername,
  }) =>
      tickets.getMyTickets(
        statusId: statusId,
        page: page,
        userId: userId,
        accountName: accountName,
        accountPhone: accountPhone,
        accountEmail: accountEmail,
        accountUsername: accountUsername,
      );

  Future<Map<String, dynamic>> reopenKomplain({
    required String ticketNo,
    required String alasan,
  }) =>
      tickets.reopenKomplain(ticketNo: ticketNo, alasan: alasan);

  Future<Map<String, dynamic>> getPendingNoteTxt(String ticketNo) =>
      tickets.getPendingNoteTxt(ticketNo);

  // ----------------------------------------------------------------
  // TECHNICIAN
  // ----------------------------------------------------------------
  Future<TechnicianQueueResult> getTechnicianQueue({int? limit}) =>
      technician.getQueue(limit: limit);

  Future<TechnicianHistoryResult> getTechnicianHistory({int? limit}) =>
      technician.getHistory(limit: limit);

  Future<Map<String, dynamic>> claimKomplain(
    String ticketNo, {
    int? komplainId,
    int? userId,
  }) =>
      technician.claimKomplain(
        ticketNo,
        komplainId: komplainId,
        userId: userId,
      );

  Future<Map<String, dynamic>> joinKomplain(
    String ticketNo, {
    int? komplainId,
    int? userId,
    int? currentStatusId,
    List<int>? existingAssignIds,
  }) =>
      technician.joinKomplain(
        ticketNo,
        komplainId: komplainId,
        userId: userId,
        currentStatusId: currentStatusId,
        existingAssignIds: existingAssignIds,
      );

  Future<Map<String, dynamic>> resumeKomplain(
    String ticketNo, {
    String? catatan,
  }) =>
      technician.resumeKomplain(ticketNo, catatan: catatan);

  Future<Map<String, dynamic>> cancelKomplain(
    String ticketNo, {
    required String alasan,
  }) =>
      technician.cancelKomplain(ticketNo, alasan: alasan);

  Future<Map<String, dynamic>> completeAdminKomplain({
    required String ticketNo,
    String? catatan,
  }) =>
      technician.completeKomplain(ticketNo: ticketNo, catatan: catatan);

  Future<Map<String, dynamic>> submitAdminPendingNote({
    required String ticketNo,
    required String catatan,
  }) =>
      technician.submitPendingNote(ticketNo: ticketNo, catatan: catatan);

  // ----------------------------------------------------------------
  // QR PETUGAS & STIKER RUANGAN
  // ----------------------------------------------------------------
  Future<Map<String, dynamic>> getQrOnDuty() => qr.getQrOnDuty();

  Future<List<RoomSticker>> getQrRooms({String? unit, String? ruangan}) =>
      qr.getQrRooms(unit: unit, ruangan: ruangan);

  Future<RoomScanResult> scanRoomQr(String payload) => qr.scanRoomQr(payload);

  Future<RoomScanResult> verifyDutyQr(String payload) =>
      qr.verifyDutyQr(payload);

  Future<Map<String, dynamic>> toggleAdminOnDuty({
    required bool isOnDuty,
    int? userId,
  }) =>
      qr.toggleOnDuty(isOnDuty: isOnDuty, userId: userId);

  // ----------------------------------------------------------------
  // AUTH & PROFILE
  // ----------------------------------------------------------------
  Future<LoginUserResult> login({
    required String username,
    required String password,
  }) =>
      auth.login(username: username, password: password);

  Future<LoginUserResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) =>
      auth.register(
        name: name,
        username: username,
        email: email,
        password: password,
        jenisPelapor: jenisPelapor,
        unitKerja: unitKerja,
        ruangan: ruangan,
        noTelepon: noTelepon,
        extension: extension,
      );

  Future<void> logout() async {
    await auth.logout();
    setAuthToken(null);
  }

  Future<LoginUserResult> getMe() => auth.getMe();

  Future<UserProfile> getProfile() => auth.getProfile();

  Future<UserProfile> updateProfile({
    required String name,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) =>
      auth.updateProfile(
        name: name,
        jenisPelapor: jenisPelapor,
        unitKerja: unitKerja,
        ruangan: ruangan,
        noTelepon: noTelepon,
        extension: extension,
      );

  // ----------------------------------------------------------------
  // ADMIN & MONITORING
  // ----------------------------------------------------------------
  Future<AdminDashboardKomplainData> getAdminDashboardKomplain({
    required String bulan,
  }) =>
      admin.getDashboardKomplain(bulan: bulan);

  Future<KomplainItem> submitAdminTindakLanjut({
    int? komplainId,
    int? assignId,
    required String ticketNo,
    required int statusId,
    List<int>? teknisiIds,
    String? catatan,
  }) async {
    final data = await admin.submitTindakLanjut(
      komplainId: komplainId,
      assignId: assignId,
      ticketNo: ticketNo,
      statusId: statusId,
      teknisiIds: teknisiIds,
      catatan: catatan,
    );
    return KomplainItem(raw: data);
  }

  Future<List<Map<String, dynamic>>> getAdminPermintaanList() =>
      admin.getPermintaanList();

  Future<TicketDetail> getAdminPermintaanDetail(int? id) =>
      admin.getPermintaanDetail(id);

  Future<Map<String, dynamic>> updateAdminPermintaanStatus({
    int? permintaanId,
    Object? assignTo,
    required String ticketNo,
    required String status,
    String? tanggalEstimasi,
    String? keterangan,
    bool sendEmail = true,
    List<PlatformFile> files = const [],
  }) =>
      admin.updatePermintaanStatus(
        permintaanId: permintaanId,
        assignTo: assignTo,
        ticketNo: ticketNo,
        status: status,
        tanggalEstimasi: tanggalEstimasi,
        keterangan: keterangan,
        sendEmail: sendEmail,
        files: files,
      );

  Future<Map<String, dynamic>> resendAdminPermintaanEmail({
    required String ticketNo,
  }) =>
      admin.resendPermintaanEmail(ticketNo: ticketNo);

  Future<Map<String, dynamic>> importAdminKomplainExcel(PlatformFile file) =>
      admin.importKomplainExcel(file);

  Future<Map<String, dynamic>> getRatingReport({
    String? bulan,
    int? teknisi,
  }) =>
      admin.getRatingReport(bulan: bulan, teknisi: teknisi);

  Future<List<Map<String, dynamic>>> getAdminAssignKomplainList({
    int? teknisi,
    int? rating,
    bool? sudahRating,
    bool? isEnd,
    String? tanggalAwal,
    String? tanggalAkhir,
    String? search,
    int page = 1,
    int? perPage,
  }) =>
      admin.getAssignKomplainList(
        teknisi: teknisi,
        rating: rating,
        sudahRating: sudahRating,
        isEnd: isEnd,
        tanggalAwal: tanggalAwal,
        tanggalAkhir: tanggalAkhir,
        search: search,
        page: page,
        perPage: perPage,
      );

  Future<Map<String, dynamic>> getAdminAssignKomplainDetail(int id) =>
      admin.getAssignKomplainDetail(id);

  Future<Map<String, dynamic>> updateAdminKomplain({
    required String ticketNo,
    required String unitKerja,
    required String pic,
    String? noTelepon,
    required String kerusakan,
    required String keterangan,
    String? alasanEdit,
  }) =>
      admin.updateKomplain(
        ticketNo: ticketNo,
        unitKerja: unitKerja,
        pic: pic,
        noTelepon: noTelepon,
        kerusakan: kerusakan,
        keterangan: keterangan,
        alasanEdit: alasanEdit,
      );

  Future<List<Map<String, dynamic>>> getAdminAnnouncements() =>
      admin.getAnnouncements();

  Future<Map<String, dynamic>> createAdminAnnouncement({
    required String title,
    required String message,
    String severity = 'warning',
    int? durationHours,
  }) =>
      admin.createAnnouncement(
        title: title,
        message: message,
        severity: severity,
        durationHours: durationHours,
      );

  Future<Map<String, dynamic>> toggleAdminAnnouncement(int id) =>
      admin.toggleAnnouncement(id);

  Future<void> deleteAdminAnnouncement(int id) => admin.deleteAnnouncement(id);

  Future<Map<String, dynamic>> getAdminSlaAlerts({
    int thresholdMinutes = 240,
  }) =>
      admin.getSlaAlerts(thresholdMinutes: thresholdMinutes);

  Future<Map<String, dynamic>> getAdminTeknisiShift() =>
      admin.getTeknisiShift();

  Future<Map<String, dynamic>> startProcessKomplain(
    String ticketNo, {
    int? assignId,
    String? catatan,
  }) =>
      technician.startProcessKomplain(
        ticketNo,
        assignId: assignId,
        catatan: catatan,
      );

  Future<Map<String, dynamic>> exportAdminMonthlyReport({
    required String bulan,
    String? kategori,
  }) =>
      admin.exportMonthlyReport(bulan: bulan, kategori: kategori);

  Future<List<Map<String, dynamic>>> getAdminUnclosedAssignments({
    String? search,
  }) =>
      admin.getUnclosedAssignments(search: search);

  Future<Map<String, dynamic>> finishAdminBackdateAssignment({
    required int komplainId,
    required int assignId,
  }) =>
      admin.finishBackdateAssignment(
        komplainId: komplainId,
        assignId: assignId,
      );

  Future<List<Map<String, dynamic>>> getAdminAuditLogs({int limit = 50}) =>
      admin.getAuditLogs(limit: limit);

  Future<Map<String, dynamic>> resetAdminUserPassword({
    required int userId,
    required String newPassword,
  }) =>
      admin.resetUserPassword(userId: userId, newPassword: newPassword);

  Future<Map<String, dynamic>> getAdminMonitoringHealth() =>
      monitoring.getMonitoringHealth();

  Future<Map<String, dynamic>> getAdminMonitoringQueries() =>
      monitoring.getMonitoringQueries();

  Future<Map<String, dynamic>> getAdminMonitoringSmart() =>
      monitoring.getMonitoringSmart();

  Future<Map<String, dynamic>> cancelAdminMonitoringSmartQuery({
    required String mode,
    int? pid,
  }) =>
      monitoring.cancelMonitoringSmartQuery(mode: mode, pid: pid);

  Future<List<Map<String, dynamic>>> getAdminSerenicLogs({
    String? startDate,
    String? endDate,
  }) =>
      monitoring.getSerenicLogs(startDate: startDate, endDate: endDate);

  Future<List<Map<String, dynamic>>> getAdminSerenicUnsentEncounters({
    String? startDate,
    String? endDate,
    String? search,
  }) =>
      monitoring.getSerenicUnsentEncounters(
        startDate: startDate,
        endDate: endDate,
        search: search,
      );

  Future<Map<String, dynamic>> getAdminSerenicDetail({
    required String service,
    required String date,
    String? search,
    int page = 1,
  }) =>
      monitoring.getSerenicDetail(
        service: service,
        date: date,
        search: search,
        page: page,
      );

  Future<Map<String, dynamic>> sendAdminSerenicAction(String action) =>
      monitoring.sendSerenicAction(action);

  Future<Map<String, dynamic>> postAdminSerenicEncounter(
    List<String> noregistrasi,
  ) =>
      monitoring.postSerenicEncounter(noregistrasi);

  Future<Map<String, dynamic>> updateAdminSerenicEncounterById({
    required String encounter,
    String? noteRujukan,
  }) =>
      monitoring.updateSerenicEncounterById(
        encounter: encounter,
        noteRujukan: noteRujukan,
      );

  Future<Map<String, dynamic>> updateAdminSerenicEncounter(
    List<String> noregistrasi,
  ) =>
      monitoring.updateSerenicEncounter(noregistrasi);

  Future<List<Map<String, dynamic>>> getAdminUsers() => monitoring.getUsers();

  Future<Map<String, dynamic>> toggleAdminUserActive(int id) =>
      monitoring.toggleUserActive(id);

  Future<List<Map<String, dynamic>>> getAdminAplikasi() =>
      monitoring.getAplikasi();

  Future<Map<String, dynamic>> createAdminAplikasi({
    required String namaAplikasi,
    required String url,
    String? keterangan,
    PlatformFile? gambarFile,
    PlatformFile? juknisFile,
  }) =>
      monitoring.createAplikasi(
        namaAplikasi: namaAplikasi,
        url: url,
        keterangan: keterangan,
        gambarFile: gambarFile,
        juknisFile: juknisFile,
      );

  Future<Map<String, dynamic>> updateAdminAplikasi({
    required int id,
    required String namaAplikasi,
    required String url,
    String? keterangan,
    PlatformFile? gambarFile,
    PlatformFile? juknisFile,
  }) =>
      monitoring.updateAplikasi(
        id: id,
        namaAplikasi: namaAplikasi,
        url: url,
        keterangan: keterangan,
        gambarFile: gambarFile,
        juknisFile: juknisFile,
      );

  Future<void> deleteAdminAplikasi(int id) => monitoring.deleteAplikasi(id);

  // ----------------------------------------------------------------
  // NOTIFICATIONS
  // ----------------------------------------------------------------
  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    bool unreadOnly = false,
  }) =>
      notifications.getNotifications(page: page, unreadOnly: unreadOnly);

  Future<Map<String, dynamic>> getNotificationUnreadCount() =>
      notifications.getUnreadCount();

  Future<int> markNotificationRead(int id) => notifications.markRead(id);

  Future<void> markAllNotificationsRead() => notifications.markAllRead();
}
