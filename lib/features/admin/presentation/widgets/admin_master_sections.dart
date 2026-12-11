import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';

/// Modul Master User (Teknisi IT, Manajemen Akun & Unit Kerja RSAB)
/// dilengkapi pencarian, dropdown filter role, serta paginasi bertahap
/// agar tetap ringan dan rapi saat jumlah data besar.
class AdminMasterUserSection extends StatefulWidget {
  const AdminMasterUserSection({
    super.key,
    required this.teknisiList,
    required this.units,
    this.remoteUsers = const [],
    this.onResetPassword,
    this.onToggleActive,
  });

  final List<String> teknisiList;
  final List<String> units;
  final List<Map<String, dynamic>> remoteUsers;
  final void Function(int id, String name, String email)? onResetPassword;
  final void Function(int id, String name, bool currentlyActive)? onToggleActive;

  @override
  State<AdminMasterUserSection> createState() => _AdminMasterUserSectionState();
}

class _AdminMasterUserSectionState extends State<AdminMasterUserSection> {
  static const int _userPageStep = 10;
  static const int _unitPageStep = 12;

  static const List<String> _roleOptions = [
    'Semua Role',
    'Admin IT',
    'Teknisi IT',
    'Pelapor',
  ];

  final TextEditingController _userSearchCtrl = TextEditingController();
  final TextEditingController _unitSearchCtrl = TextEditingController();

  String _userQuery = '';
  String _selectedRole = 'Semua Role';
  int _visibleUsers = _userPageStep;

  String _unitQuery = '';
  String _selectedUnitGroup = 'Semua Huruf';
  int _visibleUnits = _unitPageStep;

  @override
  void dispose() {
    _userSearchCtrl.dispose();
    _unitSearchCtrl.dispose();
    super.dispose();
  }

  String _resolveRole(Map<String, dynamic> u) {
    final isAdmin = ((u['role_id'] as num?)?.toInt() ?? 0) > 0;
    final isTeknisi =
        u['is_teknisi'] == true || (u['is_teknisi'] as num?)?.toInt() == 1;
    if (isAdmin) return 'Admin IT';
    if (isTeknisi) return 'Teknisi IT';
    return 'Pelapor';
  }

  Color _roleBadgeColor(String role) => switch (role) {
        'Admin IT' => const Color(0xFF0E7490),
        'Teknisi IT' => const Color(0xFF00796B),
        _ => const Color(0xFF0284C7),
      };

  List<Map<String, dynamic>> get _normalizedUsers {
    if (widget.remoteUsers.isNotEmpty) {
      return widget.remoteUsers;
    }
    return widget.teknisiList
        .map(
          (name) => <String, dynamic>{
            'id': 0,
            'name': name,
            'email': 'teknisi@rsabhk.co.id',
            'role_id': 0,
            'is_teknisi': 1,
          },
        )
        .toList();
  }

  List<String> get _unitGroupOptions {
    const groups = ['Semua Huruf', 'A - G', 'H - N', 'O - T', 'U - Z / Lainnya'];
    return groups;
  }

  bool _matchesUnitGroup(String unit) {
    if (_selectedUnitGroup == 'Semua Huruf') return true;
    final trimmed = unit.trim().toUpperCase();
    if (trimmed.isEmpty) return _selectedUnitGroup == 'U - Z / Lainnya';
    final code = trimmed.codeUnitAt(0);
    return switch (_selectedUnitGroup) {
      'A - G' => code >= 65 && code <= 71,
      'H - N' => code >= 72 && code <= 78,
      'O - T' => code >= 79 && code <= 84,
      _ => code < 65 || code > 84,
    };
  }

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Filter akun/user
    final allUsers = _normalizedUsers;
    final qUser = _userQuery.trim().toLowerCase();
    final filteredUsers = allUsers.where((u) {
      final role = _resolveRole(u);
      if (_selectedRole != 'Semua Role' && role != _selectedRole) {
        return false;
      }
      if (qUser.isEmpty) return true;
      final name = (u['name']?.toString() ?? '').toLowerCase();
      final email = (u['email']?.toString() ?? '').toLowerCase();
      return name.contains(qUser) || email.contains(qUser);
    }).toList();

    final shownUsers = filteredUsers.take(_visibleUsers).toList();
    final remainingUsers = filteredUsers.length - shownUsers.length;

    // Filter unit kerja
    final qUnit = _unitQuery.trim().toLowerCase();
    final filteredUnits = widget.units.where((u) {
      if (!_matchesUnitGroup(u)) return false;
      if (qUnit.isEmpty) return true;
      return u.toLowerCase().contains(qUnit);
    }).toList();

    final shownUnits = filteredUnits.take(_visibleUnits).toList();
    final remainingUnits = filteredUnits.length - shownUnits.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Card Master User & Teknisi (Search + Role Dropdown + Paginasi)
        LiquidStaggeredEntrance(
          index: 1,
          child: GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.standard,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.engineering_outlined, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.remoteUsers.isNotEmpty
                            ? 'Manajemen Akun & Teknisi (${filteredUsers.length})'
                            : 'Master Teknisi IT (${filteredUsers.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Search + Dropdown Role responsif
                LayoutBuilder(
                  builder: (context, constraints) {
                    final searchField = GlassTextFormField(
                      controller: _userSearchCtrl,
                      onChanged: (val) => setState(() {
                        _userQuery = val;
                        _visibleUsers = _userPageStep;
                      }),
                      decoration: InputDecoration(
                        hintText: 'Cari nama atau email akun...',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: accent,
                        ),
                        suffixIcon: _userQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _userSearchCtrl.clear();
                                  setState(() {
                                    _userQuery = '';
                                    _visibleUsers = _userPageStep;
                                  });
                                },
                              )
                            : null,
                      ),
                    );

                    final roleDropdown = GlassDropdownField<String>(
                      fieldKey: const ValueKey('master-user-role-dropdown'),
                      value: _selectedRole,
                      items: _roleOptions,
                      prefixIcon: Icons.badge_outlined,
                      isActive: _selectedRole != 'Semua Role',
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          _selectedRole = val;
                          _visibleUsers = _userPageStep;
                        });
                      },
                    );

                    if (constraints.maxWidth >= 460) {
                      return Row(
                        children: [
                          Expanded(flex: 3, child: searchField),
                          const SizedBox(width: 10),
                          Expanded(flex: 2, child: roleDropdown),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchField,
                        const SizedBox(height: 10),
                        roleDropdown,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  filteredUsers.isEmpty
                      ? 'Tidak ada akun yang cocok dengan filter.'
                      : 'Menampilkan ${shownUsers.length} dari ${filteredUsers.length} akun',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
                const SizedBox(height: 10),
                ...shownUsers.map((u) {
                  final uid = (u['id'] as num?)?.toInt() ?? 0;
                  final name = u['name']?.toString() ?? '-';
                  final email = u['email']?.toString() ?? '-';
                  final roleLabel = _resolveRole(u);
                  final badgeColor = _roleBadgeColor(roleLabel);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.white.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (isDark
                                ? Colors.white
                                : DashboardV2Tokens.textPrimary)
                            .withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            roleLabel == 'Admin IT'
                                ? Icons.admin_panel_settings_outlined
                                : roleLabel == 'Teknisi IT'
                                    ? Icons.engineering_outlined
                                    : Icons.person_outline_rounded,
                            size: 18,
                            color: badgeColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: DashboardV2Tokens.primaryText(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      roleLabel,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: badgeColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color:
                                      DashboardV2Tokens.subtitleText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (uid > 0 && widget.onToggleActive != null) ...[
                          Builder(
                            builder: (_) {
                              final isActive =
                                  u['is_active'] == true ||
                                  (u['is_active'] as num?)?.toInt() == 1;
                              return IconButton(
                                tooltip: isActive
                                    ? 'Nonaktifkan akun'
                                    : 'Aktifkan akun',
                                onPressed: () =>
                                    widget.onToggleActive!(uid, name, isActive),
                                icon: Icon(
                                  isActive
                                      ? Icons.toggle_on_rounded
                                      : Icons.toggle_off_outlined,
                                  size: 26,
                                  color: isActive
                                      ? const Color(0xFF00796B)
                                      : const Color(0xFF94A3B8),
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 40,
                                  minHeight: 40,
                                ),
                                visualDensity: VisualDensity.compact,
                              );
                            },
                          ),
                        ],
                        if (uid > 0 && widget.onResetPassword != null)
                          TextButton.icon(
                            onPressed: () =>
                                widget.onResetPassword!(uid, name, email),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: const Color(0xFF0E7490),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                            ),
                            icon: const Icon(
                              Icons.lock_reset_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Reset PW',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                if (remainingUsers > 0 || _visibleUsers > _userPageStep)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (remainingUsers > 0)
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _visibleUsers += _userPageStep,
                            ),
                            icon: const Icon(Icons.expand_more_rounded, size: 18),
                            label: Text(
                              'Muat Lebih Banyak (+${remainingUsers > _userPageStep ? _userPageStep : remainingUsers})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (_visibleUsers > _userPageStep)
                          TextButton(
                            onPressed: () => setState(
                              () => _visibleUsers = _userPageStep,
                            ),
                            child: const Text(
                              'Ringkas',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // 2. Card Master Unit Kerja (Search + Dropdown Kelompok Abjad + Paginasi)
        LiquidStaggeredEntrance(
          index: 2,
          child: GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.simulated,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.apartment_rounded, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Master Unit Kerja (${filteredUnits.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final searchUnit = GlassTextFormField(
                      controller: _unitSearchCtrl,
                      onChanged: (val) => setState(() {
                        _unitQuery = val;
                        _visibleUnits = _unitPageStep;
                      }),
                      decoration: InputDecoration(
                        hintText: 'Cari unit kerja / ruangan...',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: accent,
                        ),
                        suffixIcon: _unitQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian unit',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _unitSearchCtrl.clear();
                                  setState(() {
                                    _unitQuery = '';
                                    _visibleUnits = _unitPageStep;
                                  });
                                },
                              )
                            : null,
                      ),
                    );

                    final groupDropdown = GlassDropdownField<String>(
                      fieldKey: const ValueKey('master-unit-group-dropdown'),
                      value: _selectedUnitGroup,
                      items: _unitGroupOptions,
                      prefixIcon: Icons.sort_by_alpha_rounded,
                      isActive: _selectedUnitGroup != 'Semua Huruf',
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() {
                          _selectedUnitGroup = val;
                          _visibleUnits = _unitPageStep;
                        });
                      },
                    );

                    if (constraints.maxWidth >= 460) {
                      return Row(
                        children: [
                          Expanded(flex: 3, child: searchUnit),
                          const SizedBox(width: 10),
                          Expanded(flex: 2, child: groupDropdown),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchUnit,
                        const SizedBox(height: 10),
                        groupDropdown,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  filteredUnits.isEmpty
                      ? 'Unit kerja tidak ditemukan.'
                      : 'Menampilkan ${shownUnits.length} dari ${filteredUnits.length} unit kerja',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: shownUnits
                      .map((u) => GlassChip(label: u, selected: false))
                      .toList(),
                ),
                if (remainingUnits > 0 || _visibleUnits > _unitPageStep)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (remainingUnits > 0)
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _visibleUnits += _unitPageStep,
                            ),
                            icon: const Icon(Icons.expand_more_rounded, size: 18),
                            label: Text(
                              'Lihat Lainnya (+$remainingUnits)',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (_visibleUnits > _unitPageStep)
                          TextButton(
                            onPressed: () => setState(
                              () => _visibleUnits = _unitPageStep,
                            ),
                            child: const Text(
                              'Ringkas',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Modul Master Aplikasi SIMRS RSAB Harapan Kita
/// dilengkapi pencarian, dropdown kategori, dan paginasi bertahap.
class AdminMasterAplikasiSection extends StatefulWidget {
  const AdminMasterAplikasiSection({
    super.key,
    required this.isDark,
    required this.remoteAplikasi,
    this.onCreateAplikasi,
    this.onEditAplikasi,
    this.onDeleteAplikasi,
  });

  final bool isDark;
  final List<Map<String, dynamic>> remoteAplikasi;
  final VoidCallback? onCreateAplikasi;
  final void Function(Map<String, dynamic> app)? onEditAplikasi;
  final void Function(Map<String, dynamic> app)? onDeleteAplikasi;

  @override
  State<AdminMasterAplikasiSection> createState() =>
      _AdminMasterAplikasiSectionState();
}

class _AdminMasterAplikasiSectionState
    extends State<AdminMasterAplikasiSection> {
  static const int _appPageStep = 10;
  static const List<String> _categoryOptions = [
    'Semua Kategori',
    'SIMRS / Core',
    'Integrasi / Bridge',
    'Layanan / Portal',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedCategory = 'Semua Kategori';
  int _visibleApps = _appPageStep;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _inferCategory(String nama, String detail) {
    final text = '$nama $detail'.toLowerCase();
    if (text.contains('simrs') ||
        text.contains('smart') ||
        text.contains('core')) {
      return 'SIMRS / Core';
    }
    if (text.contains('serenic') ||
        text.contains('bridge') ||
        text.contains('satusehat') ||
        text.contains('datol') ||
        text.contains('integrasi')) {
      return 'Integrasi / Bridge';
    }
    return 'Layanan / Portal';
  }

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final allApps = widget.remoteAplikasi.isNotEmpty
        ? widget.remoteAplikasi
            .map(
              (a) => (
                nama: a['nama_aplikasi']?.toString() ?? 'Aplikasi SIMRS',
                kategori: a['url']?.toString() ?? '-',
                keterangan: a['keterangan']?.toString() ?? '',
                status: 'Aktif',
                raw: a as Map<String, dynamic>?,
              ),
            )
            .toList()
        : const [
            (
              nama: 'SIMRS SmartV1',
              kategori: 'Core Hospital System',
              keterangan: '',
              status: 'Aktif',
              raw: null as Map<String, dynamic>?,
            ),
            (
              nama: 'Portal Permintaan & Komplain IT',
              kategori: 'Helpdesk & Ticketing',
              keterangan: '',
              status: 'Aktif',
              raw: null as Map<String, dynamic>?,
            ),
            (
              nama: 'DATOL RSAB Harapan Kita',
              kategori: 'Data Online & Integrasi',
              keterangan: '',
              status: 'Aktif',
              raw: null as Map<String, dynamic>?,
            ),
            (
              nama: 'Serenic SatuSehat Bridge',
              kategori: 'Interoperabilitas Kemenkes',
              keterangan: '',
              status: 'Aktif',
              raw: null as Map<String, dynamic>?,
            ),
          ];

    final q = _query.trim().toLowerCase();
    final filteredApps = allApps.where((app) {
      if (_selectedCategory != 'Semua Kategori' &&
          _inferCategory(app.nama, app.kategori) != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return app.nama.toLowerCase().contains(q) ||
          app.kategori.toLowerCase().contains(q);
    }).toList();

    final shownApps = filteredApps.take(_visibleApps).toList();
    final remainingApps = filteredApps.length - shownApps.length;

    return LiquidStaggeredEntrance(
      index: 1,
      child: GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.standard,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.apps_rounded, color: accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daftar Aplikasi SIMRS (${filteredApps.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                ),
                if (widget.onCreateAplikasi != null)
                  FilledButton.icon(
                    onPressed: widget.onCreateAplikasi,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Tambah'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final searchField = GlassTextFormField(
                  controller: _searchCtrl,
                  onChanged: (val) => setState(() {
                    _query = val;
                    _visibleApps = _appPageStep;
                  }),
                  decoration: InputDecoration(
                    hintText: 'Cari nama aplikasi atau URL...',
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: accent,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian aplikasi',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _query = '';
                                _visibleApps = _appPageStep;
                              });
                            },
                          )
                        : null,
                  ),
                );

                final categoryDropdown = GlassDropdownField<String>(
                  fieldKey: const ValueKey('master-aplikasi-category-dropdown'),
                  value: _selectedCategory,
                  items: _categoryOptions,
                  prefixIcon: Icons.category_outlined,
                  isActive: _selectedCategory != 'Semua Kategori',
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _selectedCategory = val;
                      _visibleApps = _appPageStep;
                    });
                  },
                );

                if (constraints.maxWidth >= 460) {
                  return Row(
                    children: [
                      Expanded(flex: 3, child: searchField),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: categoryDropdown),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 10),
                    categoryDropdown,
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Text(
              filteredApps.isEmpty
                  ? 'Aplikasi tidak ditemukan.'
                  : 'Menampilkan ${shownApps.length} dari ${filteredApps.length} aplikasi',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
            const SizedBox(height: 10),
            ...shownApps.map(
              (app) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: widget.isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (widget.isDark
                              ? Colors.white
                              : DashboardV2Tokens.textPrimary)
                          .withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.web_asset_rounded, color: accent, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.nama,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                            Text(
                              app.kategori,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                            if (app.keterangan.trim().isNotEmpty)
                              Text(
                                app.keterangan,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: DashboardV2Tokens.subtitleText(context)
                                      .withValues(alpha: 0.85),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (app.raw != null &&
                          (widget.onEditAplikasi != null ||
                              widget.onDeleteAplikasi != null)) ...[
                        if (widget.onEditAplikasi != null)
                          IconButton(
                            tooltip: 'Edit aplikasi',
                            onPressed: () => widget.onEditAplikasi!(app.raw!),
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: accent,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        if (widget.onDeleteAplikasi != null)
                          IconButton(
                            tooltip: 'Hapus aplikasi',
                            onPressed: () =>
                                widget.onDeleteAplikasi!(app.raw!),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: Color(0xFFDC2626),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                      ] else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            app.status,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (remainingApps > 0 || _visibleApps > _appPageStep)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (remainingApps > 0)
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _visibleApps += _appPageStep),
                        icon: const Icon(Icons.expand_more_rounded, size: 18),
                        label: Text(
                          'Muat Lebih Banyak (+${remainingApps > _appPageStep ? _appPageStep : remainingApps})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    if (_visibleApps > _appPageStep)
                      TextButton(
                        onPressed: () =>
                            setState(() => _visibleApps = _appPageStep),
                        child: const Text(
                          'Ringkas',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
