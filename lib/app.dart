import 'package:flutter/material.dart';

import 'pages/dashboard_page.dart';
import 'pages/admin_analytics_page.dart';
import 'pages/guest_auth_page.dart';
import 'pages/public_home_page.dart';
import 'pages/reservations_page.dart';
import 'pages/rooms_page.dart';
import 'state/resort_controller.dart';
import 'services/resort_api.dart';
import 'theme/app_theme.dart';
import 'widgets/management_pages.dart';

class ResortSystemApp extends StatefulWidget {
  const ResortSystemApp({required this.controller, super.key});

  final ResortController controller;

  @override
  State<ResortSystemApp> createState() => _ResortSystemAppState();
}

class _ResortSystemAppState extends State<ResortSystemApp> {
  bool _darkMode = false;

  void _toggleDarkMode() {
    setState(() => _darkMode = !_darkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AuraLux Resort & Spa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: PublicHomePage(
        controller: widget.controller,
        adminHomeBuilder: (admin, onLogout) => ResortShell(
          controller: widget.controller,
          isDarkMode: _darkMode,
          onToggleDarkMode: _toggleDarkMode,
          admin: admin,
          onAdminLogout: onLogout,
        ),
      ),
    );
  }
}

class ResortShell extends StatefulWidget {
  const ResortShell({
    required this.controller,
    required this.isDarkMode,
    required this.onToggleDarkMode,
    this.admin,
    this.onAdminLogout,
    super.key,
  });

  final ResortController controller;
  final bool isDarkMode;
  final VoidCallback onToggleDarkMode;
  final AdminProfile? admin;
  final VoidCallback? onAdminLogout;

  @override
  State<ResortShell> createState() => _ResortShellState();
}

class _ResortShellState extends State<ResortShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.load();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        controller: widget.controller,
        onBrowseRooms: () => _selectTab(1),
        onRequestService: () => _selectTab(3),
        onOpenReservations: () => setState(() => _selectedIndex = 5),
      ),
      RoomsPage(controller: widget.controller),
      GuestDirectoryPage(controller: widget.controller),
      ServiceRequestsPage(adminToken: widget.admin?.token),
      BillingPage(adminToken: widget.admin?.token),
      ReservationsPage(
        controller: widget.controller,
        adminToken: widget.admin?.token,
      ),
      if (widget.admin != null)
        AdminAnalyticsPage(
          api: ResortApi(),
          admin: widget.admin!,
          onLogout: widget.onAdminLogout ?? () {},
          embedded: true,
        ),
    ];

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final pendingCount = widget.controller.pendingCount;
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _TopHeader(
                  darkMode: widget.isDarkMode,
                  pendingCount: pendingCount,
                  hasActiveRooms: widget.controller.rooms.any(
                    (room) => room.isActive,
                  ),
                  onToggleDarkMode: widget.onToggleDarkMode,
                  onNewBooking: () =>
                      showNewBookingDialog(context, widget.controller),
                  onSignIn: () => _openAccount(createAccount: false),
                  onCreateAccount: () => _openAccount(createAccount: true),
                  admin: widget.admin,
                  onAdminLogout: widget.onAdminLogout,
                ),
                _MainNavigation(
                  selectedIndex: _selectedIndex == 5
                      ? 0
                      : _selectedIndex == 6
                      ? 5
                      : _selectedIndex,
                  showAnalytics: widget.admin != null,
                  onSelected: (index) => _selectTab(index == 5 ? 6 : index),
                ),
                Expanded(
                  child: widget.controller.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : widget.controller.errorMessage != null
                      ? _ConnectionError(
                          message: widget.controller.errorMessage!,
                          onRetry: widget.controller.load,
                        )
                      : pages[_selectedIndex],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _selectTab(int index) => setState(() => _selectedIndex = index);

  void _openAccount({required bool createAccount}) {
    final navigator = Navigator.of(context);
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => GuestAuthPage(
          api: ResortApi(),
          controller: widget.controller,
          createAccountInitially: createAccount,
          onClose: navigator.pop,
          onAdminAuthenticated: (admin) {
            navigator.pushReplacement<void, void>(
              MaterialPageRoute<void>(
                builder: (_) => ResortShell(
                  controller: widget.controller,
                  isDarkMode: widget.isDarkMode,
                  onToggleDarkMode: widget.onToggleDarkMode,
                  admin: admin,
                  onAdminLogout: navigator.pop,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  const _TopHeader({
    required this.darkMode,
    required this.pendingCount,
    required this.hasActiveRooms,
    required this.onToggleDarkMode,
    required this.onNewBooking,
    required this.onSignIn,
    required this.onCreateAccount,
    this.admin,
    this.onAdminLogout,
  });

  final bool darkMode;
  final int pendingCount;
  final bool hasActiveRooms;
  final VoidCallback onToggleDarkMode;
  final VoidCallback onNewBooking;
  final VoidCallback onSignIn;
  final VoidCallback onCreateAccount;
  final AdminProfile? admin;
  final VoidCallback? onAdminLogout;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final compactAccountActions = constraints.maxWidth < 760;
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.45),
              ),
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 28,
            vertical: 14,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.blue, AppTheme.cyan],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.blue.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'AuraLux Resort & Spa',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppTheme.blue,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        if (!compact)
                          Text(
                            'Flutter Material Management Suite',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: Theme.of(context).hintColor),
                          ),
                      ],
                    ),
                  ),
                  if (admin == null) ...[
                    if (compactAccountActions) ...[
                      IconButton(
                        onPressed: onSignIn,
                        tooltip: 'Sign in',
                        icon: const Icon(Icons.login_rounded),
                      ),
                      IconButton(
                        onPressed: onCreateAccount,
                        tooltip: 'Create account',
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                      ),
                    ] else ...[
                      TextButton.icon(
                        onPressed: onSignIn,
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('Sign in'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onCreateAccount,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Create account'),
                      ),
                    ],
                  ],
                  IconButton(
                    tooltip: darkMode ? 'Light mode' : 'Dark mode',
                    onPressed: onToggleDarkMode,
                    icon: Icon(
                      darkMode
                          ? Icons.wb_sunny_outlined
                          : Icons.nightlight_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: hasActiveRooms ? onNewBooking : null,
                    icon: const Icon(Icons.add, size: 19),
                    label: Text(compact ? 'Booking' : 'New Booking'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.blue,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 12 : 18,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                  if (!compact && pendingCount > 0) ...[
                    const SizedBox(width: 10),
                    Tooltip(
                      message: '$pendingCount pending bookings',
                      child: const Icon(
                        Icons.circle,
                        color: AppTheme.cyan,
                        size: 9,
                      ),
                    ),
                  ],
                  if (admin != null) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Signed in as ${admin!.fullName}',
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppTheme.blue.withValues(alpha: .1),
                        foregroundColor: AppTheme.blue,
                        child: Text(
                          admin!.fullName.isEmpty
                              ? 'A'
                              : admin!.fullName[0].toUpperCase(),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Log out',
                      onPressed: onAdminLogout,
                      icon: const Icon(Icons.logout_rounded),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MainNavigation extends StatelessWidget {
  const _MainNavigation({
    required this.selectedIndex,
    required this.showAnalytics,
    required this.onSelected,
  });

  final int selectedIndex;
  final bool showAnalytics;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.grid_view_rounded, 'Dashboard'),
    (Icons.apartment_outlined, 'Rooms & Villas'),
    (Icons.groups_2_outlined, 'Guest Directory'),
    (Icons.bolt_rounded, 'Service Requests'),
    (Icons.receipt_long_outlined, 'Billing & Invoices'),
    (Icons.query_stats_rounded, 'Data Analytics'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = showAnalytics ? _items : _items.take(5).toList();
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.45),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < items.length; index++)
              _NavigationItem(
                icon: items[index].$1,
                label: items[index].$2,
                selected: selectedIndex == index,
                onTap: () => onSelected(index),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.blue : Theme.of(context).hintColor;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppTheme.cyan : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionError extends StatelessWidget {
  const _ConnectionError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 16),
            const Text('Hindi makakonekta sa API/MySQL server.'),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Subukan muli'),
            ),
          ],
        ),
      ),
    );
  }
}
