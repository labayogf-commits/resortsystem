import 'package:flutter/material.dart';

import '../services/resort_api.dart';
import '../state/resort_controller.dart';
import 'guest_auth_page.dart';

class PublicHomePage extends StatefulWidget {
  const PublicHomePage({
    required this.controller,
    required this.adminHomeBuilder,
    super.key,
  });

  final ResortController controller;
  final Widget Function(AdminProfile admin, VoidCallback onLogout)
  adminHomeBuilder;

  @override
  State<PublicHomePage> createState() => _PublicHomePageState();
}

class _PublicHomePageState extends State<PublicHomePage> {
  static const _green = Color(0xFF2F7D32);
  static const _ink = Color(0xFF091128);

  @override
  void initState() {
    super.initState();
    widget.controller.load();
  }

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
                builder: (_) => widget.adminHomeBuilder(admin, navigator.pop),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F7EF),
      body: SafeArea(
        child: Column(
          children: [
            _header(context),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 760;
                  return SingleChildScrollView(
                    padding: EdgeInsets.all(compact ? 16 : 36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1376),
                        child: SizedBox(
                          height: compact ? null : 560,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: compact
                                ? Column(
                                    children: [
                                      _welcomePanel(context),
                                      SizedBox(
                                        height: 330,
                                        child: _imagePanel(),
                                      ),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      Expanded(child: _welcomePanel(context)),
                                      Expanded(child: _imagePanel()),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Container(
      height: 72,
      padding: EdgeInsets.symmetric(
        horizontal: constraints.maxWidth < 500 ? 12 : 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5EAE3))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1376),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.apartment_rounded, color: _green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'FAT LAB RESORT BOOKING AND RESERVATION',
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (constraints.maxWidth < 500
                              ? Theme.of(context).textTheme.labelLarge
                              : Theme.of(context).textTheme.titleMedium)
                          ?.copyWith(
                            color: _ink,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.3,
                          ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => _openAccount(createAccount: false),
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(
                    horizontal: constraints.maxWidth < 500 ? 12 : 22,
                    vertical: 14,
                  ),
                ),
                child: const Text('SIGN IN'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _welcomePanel(BuildContext context) => Container(
    color: Colors.white,
    padding: const EdgeInsets.all(48),
    constraints: const BoxConstraints(minHeight: 430),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'WELCOME TO',
          style: TextStyle(
            color: _green,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'FAT LAB RESORT BOOKING AND RESERVATION',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            color: _ink,
            fontWeight: FontWeight.w900,
            height: 1.04,
            letterSpacing: -1.5,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Guests can register, reserve rooms, and review their reservations. '
          'Our team is ready to help make your island stay comfortable.',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: const Color(0xFF667085),
            height: 1.65,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 30),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton(
              onPressed: () => _openAccount(createAccount: false),
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 17,
                ),
              ),
              child: const Text('Sign In'),
            ),
            OutlinedButton(
              onPressed: () => _openAccount(createAccount: true),
              style: OutlinedButton.styleFrom(
                foregroundColor: _ink,
                side: const BorderSide(color: Color(0xFFD9E3DA)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 17,
                ),
              ),
              child: const Text('Register as Guest'),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _imagePanel() => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset('assets/images/rooms/suite-1.jpg', fit: BoxFit.cover),
      Positioned(
        left: 24,
        right: 24,
        bottom: 22,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ColoredBox(
            color: Colors.white.withValues(alpha: .82),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'GUEST ACCESS',
                    style: TextStyle(
                      color: _green,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.6,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Rooms, reservations, and a relaxing stay.',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
