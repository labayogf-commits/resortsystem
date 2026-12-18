import 'package:flutter/material.dart';

import '../models/room.dart';
import '../services/resort_api.dart';
import '../state/resort_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_format.dart';
import 'reservations_page.dart';

enum _AuthMode { guestSignIn, adminSignIn, guestRegister }

class GuestAuthPage extends StatefulWidget {
  const GuestAuthPage({
    required this.api,
    required this.controller,
    required this.onAdminAuthenticated,
    this.createAccountInitially = false,
    this.onClose,
    super.key,
  });
  final ResortApi api;
  final ResortController controller;
  final ValueChanged<AdminProfile> onAdminAuthenticated;
  final bool createAccountInitially;
  final VoidCallback? onClose;

  @override
  State<GuestAuthPage> createState() => _GuestAuthPageState();
}

class _GuestAuthPageState extends State<GuestAuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late _AuthMode _mode;
  bool _busy = false;
  bool _hidePassword = true;
  GuestProfile? _guest;

  bool get _register => _mode == _AuthMode.guestRegister;
  bool get _adminLogin => _mode == _AuthMode.adminSignIn;

  @override
  void initState() {
    super.initState();
    _mode = widget.createAccountInitially
        ? _AuthMode.guestRegister
        : _AuthMode.guestSignIn;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      if (_register) {
        final profile = await widget.api.guestAuth(
          action: 'register',
          email: _email.text.trim(),
          password: _password.text,
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
        );
        if (mounted) setState(() => _guest = profile);
      } else if (_adminLogin) {
        final admin = await widget.api.adminAuth(
          action: 'login',
          email: _email.text.trim(),
          password: _password.text,
        );
        if (mounted) widget.onAdminAuthenticated(admin);
      } else {
        final result = await widget.api.signIn(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!mounted) return;
        if (result.admin != null) {
          widget.onAdminAuthenticated(result.admin!);
        } else if (result.guest != null) {
          setState(() => _guest = result.guest);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guest = _guest;
    if (guest != null) {
      return _GuestWelcome(
        guest: guest,
        controller: widget.controller,
        onLogout: () {
          if (widget.onClose != null) {
            widget.onClose!();
          } else {
            setState(() => _guest = null);
          }
        },
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final narrow = box.maxWidth < 720;
                      final form = _buildForm(context);
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: narrow
                            ? Column(
                                children: [
                                  _brandPanel(context, compact: true),
                                  Padding(
                                    padding: const EdgeInsets.all(28),
                                    child: form,
                                  ),
                                ],
                              )
                            : IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(child: _brandPanel(context)),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(40),
                                        child: form,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      );
                    },
                  ),
                ),
              ),
            ),
            if (widget.onClose != null)
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  onPressed: widget.onClose,
                  tooltip: 'Back to homepage',
                  icon: const Icon(Icons.close),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _brandPanel(BuildContext context, {bool compact = false}) => Container(
    constraints: BoxConstraints(minHeight: compact ? 190 : 580),
    padding: const EdgeInsets.all(34),
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF34328E), Color(0xFF087083), Color(0xFF111B31)],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.apartment_rounded, color: Colors.white),
        ),
        const SizedBox(height: 22),
        Text(
          'AuraLux Resort & Spa',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Your island escape starts here.',
          style: TextStyle(color: Color(0xFFD4E7F4), fontSize: 15),
        ),
        if (!compact) ...[
          const SizedBox(height: 38),
          const _Benefit(
            icon: Icons.bed_outlined,
            label: 'Discover rooms and villas',
          ),
          const SizedBox(height: 17),
          const _Benefit(
            icon: Icons.calendar_month_outlined,
            label: 'Keep your stay details together',
          ),
          const SizedBox(height: 17),
          const _Benefit(
            icon: Icons.verified_user_outlined,
            label: 'A personal resort account',
          ),
        ],
      ],
    ),
  );

  Widget _buildForm(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Guest'),
              icon: Icon(Icons.check),
            ),
            ButtonSegment(
              value: true,
              label: Text('Admin'),
              icon: Icon(Icons.admin_panel_settings_outlined),
            ),
          ],
          selected: {_adminLogin},
          onSelectionChanged: _busy
              ? null
              : (value) => setState(
                  () => _mode = value.first
                      ? _AuthMode.adminSignIn
                      : _register
                      ? _AuthMode.guestRegister
                      : _AuthMode.guestSignIn,
                ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Sign In'),
              icon: Icon(Icons.check),
            ),
            ButtonSegment(
              value: true,
              label: Text('Create Account'),
              icon: Icon(Icons.person_add_alt_1),
            ),
          ],
          selected: {_register},
          onSelectionChanged: _busy
              ? null
              : (value) => setState(
                  () => _mode = value.first
                      ? _AuthMode.guestRegister
                      : _adminLogin
                      ? _AuthMode.adminSignIn
                      : _AuthMode.guestSignIn,
                ),
        ),
        const SizedBox(height: 20),
        Text(
          _register
              ? 'Create your guest account'
              : _adminLogin
              ? 'Administrator sign in'
              : 'Welcome back',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 7),
        Text(
          _register
              ? 'Guest accounts are for resort guests, not administrators.'
              : _adminLogin
              ? 'Sign in to manage rooms and reservations.'
              : 'Sign in to continue to AuraLux.',
          style: TextStyle(color: Theme.of(context).hintColor),
        ),
        const SizedBox(height: 26),
        if (_register) ...[
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Ilagay ang buong pangalan.'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Ilagay ang phone number.'
                : null,
          ),
          const SizedBox(height: 14),
        ],
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email address',
            prefixIcon: Icon(Icons.mail_outline),
          ),
          validator: (v) => (v == null || !v.contains('@'))
              ? 'Ilagay ang wastong email.'
              : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _password,
          obscureText: _hidePassword,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          validator: (v) =>
              (v == null || v.length < (_adminLogin ? 1 : 8))
              ? _adminLogin
                    ? 'Ilagay ang admin password.'
                    : 'Kailangan ng hindi bababa sa 8 character.'
              : null,
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.blue,
              foregroundColor: Colors.white,
            ),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _register
                        ? 'Create guest account'
                        : _adminLogin
                        ? 'Admin log in'
                        : 'Log in',
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: _busy
                ? null
                : () => setState(
                    () => _mode = _register
                        ? _AuthMode.guestSignIn
                        : _AuthMode.guestRegister,
                  ),
            child: Text(
              _register
                  ? 'May account ka na? Mag-log in'
              : 'Gumawa ng guest account',
            ),
          ),
        ),
      ],
    ),
  );
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: const Color(0xFF54E3F4), size: 20),
      const SizedBox(width: 12),
      Text(label, style: const TextStyle(color: Colors.white)),
    ],
  );
}

class _GuestWelcome extends StatelessWidget {
  const _GuestWelcome({
    required this.guest,
    required this.controller,
    required this.onLogout,
  });

  final GuestProfile guest;
  final ResortController controller;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final rooms = controller.rooms.where((room) => room.isActive).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('AuraLux Resort & Spa'),
        actions: [
          TextButton.icon(
            onPressed: () => _requestService(context),
            icon: const Icon(Icons.room_service_outlined),
            label: const Text('Request service'),
          ),
          TextButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, ${guest.fullName}!',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text('Signed in as ${guest.email}. Pumili ng kuwarto para magpa-reserve.'),
                const SizedBox(height: 24),
                if (rooms.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Walang available na kuwarto ngayon. Pakitingnan muli mamaya.',
                      ),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 850
                          ? 3
                          : constraints.maxWidth >= 560
                          ? 2
                          : 1;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: rooms.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          mainAxisExtent: 330,
                        ),
                        itemBuilder: (context, index) => _GuestRoomCard(
                          room: rooms[index],
                          onReserve: () => _reserve(context, rooms[index]),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reserve(BuildContext context, ResortRoom room) async {
    final created = await showNewBookingDialog(
      context,
      controller,
      initialRoomId: room.id,
      guestName: guest.fullName,
      phone: guest.phone,
    );
    if (created && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Naipadala na ang reservation request.')),
      );
    }
  }

  Future<void> _requestService(BuildContext context) async {
    const categories = [
      'Housekeeping',
      'Food and beverage',
      'Maintenance',
      'Transportation',
      'Other',
    ];
    final detailsController = TextEditingController();
    var category = categories.first;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Request a service'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Service'),
                items: [
                  for (final item in categories)
                    DropdownMenuItem(value: item, child: Text(item)),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => category = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: detailsController,
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'How can we help?',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Send request'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true) {
      detailsController.dispose();
      return;
    }
    final details = detailsController.text.trim();
    detailsController.dispose();
    if (details.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ilagay kung anong serbisyo ang kailangan.')),
        );
      }
      return;
    }
    try {
      await ResortApi().createServiceRequest(
        guestToken: guest.token,
        category: category,
        details: details,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Naipadala na ang service request.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }
}

class _GuestRoomCard extends StatelessWidget {
  const _GuestRoomCard({required this.room, required this.onReserve});

  final ResortRoom room;
  final VoidCallback onReserve;

  @override
  Widget build(BuildContext context) {
    final category = room.category.toLowerCase();
    final imagePath = category.contains('villa') || category.contains('cottage')
        ? 'assets/images/rooms/villa-1.jpg'
        : category.contains('suite') || category.contains('ocean')
        ? 'assets/images/rooms/suite-1.jpg'
        : 'assets/images/rooms/standard-room-1.jpg';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            imagePath,
            height: 130,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    room.category,
                    style: TextStyle(color: Theme.of(context).hintColor),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      const Icon(Icons.people_outline, size: 19),
                      const SizedBox(width: 6),
                      Text('Up to ${room.capacity} guests'),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${formatPeso(room.nightlyRate)} / night',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.blue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onReserve,
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: const Text('Reserve this room'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
