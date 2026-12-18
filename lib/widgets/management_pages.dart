import 'package:flutter/material.dart';

import '../models/billing_invoice.dart';
import '../models/reservation.dart';
import '../models/service_request.dart';
import '../services/resort_api.dart';
import '../state/resort_controller.dart';
import '../theme/app_theme.dart';
import 'app_format.dart';
import 'receipt_print_stub.dart'
    if (dart.library.html) 'receipt_print_web.dart' as receipt_print;

class GuestDirectoryPage extends StatelessWidget {
  const GuestDirectoryPage({required this.controller, super.key});

  final ResortController controller;

  @override
  Widget build(BuildContext context) {
    final guests = <String, ResortReservation>{};
    for (final booking in controller.reservations) {
      final key = booking.phone.trim().isEmpty
          ? booking.guestName.trim().toLowerCase()
          : booking.phone.trim();
      guests.putIfAbsent(key, () => booking);
    }
    final entries = guests.values.toList()
      ..sort((a, b) => a.guestName.compareTo(b.guestName));
    return _PageFrame(
      title: 'Guest Directory',
      subtitle: 'Guest contacts collected from resort reservations.',
      child: entries.isEmpty
          ? const _EmptyPanel(
              icon: Icons.groups_2_outlined,
              title: 'No guests yet',
              message:
                  'Guest profiles will appear here when reservations are added.',
            )
          : Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final guest in entries)
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.blue.withValues(alpha: 0.1),
                        foregroundColor: AppTheme.blue,
                        child: Text(
                          guest.guestName.isEmpty
                              ? '?'
                              : guest.guestName[0].toUpperCase(),
                        ),
                      ),
                      title: Text(
                        guest.guestName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        guest.phone.isEmpty ? 'No phone number' : guest.phone,
                      ),
                      trailing: Text(
                        '${controller.reservations.where((booking) => booking.phone == guest.phone).length} booking(s)',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class ServiceRequestsPage extends StatefulWidget {
  const ServiceRequestsPage({required this.adminToken, super.key});

  final String? adminToken;

  @override
  State<ServiceRequestsPage> createState() => _ServiceRequestsPageState();
}

class _ServiceRequestsPageState extends State<ServiceRequestsPage> {
  final _api = ResortApi();
  List<ResortServiceRequest> _requests = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = widget.adminToken;
    if (token == null) {
      setState(() {
        _loading = false;
        _error = 'Mag-sign in bilang admin upang makita ang service requests.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final requests = await _api.fetchServiceRequests(token);
      if (mounted) setState(() => _requests = requests);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(
    ResortServiceRequest request,
    ServiceRequestStatus status,
  ) async {
    final token = widget.adminToken;
    if (token == null) return;
    try {
      final updated = await _api.updateServiceRequestStatus(
        id: request.id,
        status: status,
        adminToken: token,
      );
      if (mounted) {
        setState(() {
          _requests = _requests
              .map((item) => item.id == updated.id ? updated : item)
              .toList();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => _PageFrame(
    title: 'Service Requests',
    subtitle: 'Track guest requests and resort team follow-ups.',
    child: Column(
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(36),
            child: CircularProgressIndicator(),
          )
        else if (_error != null)
          _EmptyPanel(
            icon: Icons.cloud_off_outlined,
            title: 'Hindi ma-load ang service requests',
            message: _error!,
          )
        else if (_requests.isEmpty)
          const _EmptyPanel(
            icon: Icons.bolt_rounded,
            title: 'Wala pang service requests',
            message:
                'Lalabas dito ang mga request na ipapadala ng mga naka-sign in na guest.',
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final request in _requests)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.blue.withValues(alpha: .1),
                      foregroundColor: AppTheme.blue,
                      child: const Icon(Icons.room_service_outlined),
                    ),
                    title: Text(
                      '${request.category} · ${request.guestName}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        '${request.roomName.isEmpty ? 'No room specified' : request.roomName} · ${request.createdAt.toLocal()}\n${request.details}',
                      ),
                    ),
                    isThreeLine: true,
                    trailing: DropdownButton<ServiceRequestStatus>(
                      value: request.status,
                      onChanged: (status) => status == null
                          ? null
                          : _changeStatus(request, status),
                      items: [
                        for (final status in ServiceRequestStatus.values)
                          DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ),
      ],
    ),
  );
}

class BillingPage extends StatefulWidget {
  const BillingPage({required this.adminToken, super.key});

  final String? adminToken;

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  final _api = ResortApi();
  List<BillingInvoice> _invoices = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final token = widget.adminToken;
    if (token == null) {
      setState(() {
        _loading = false;
        _error = 'Mag-sign in bilang admin upang makita ang billing records.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final invoices = await _api.fetchInvoices(token);
      if (mounted) setState(() => _invoices = invoices);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changePaymentStatus(
    BillingInvoice invoice,
    InvoicePaymentStatus status,
  ) async {
    final token = widget.adminToken;
    if (token == null) return;
    try {
      final updated = await _api.updateInvoicePaymentStatus(
        invoiceId: invoice.id,
        paymentStatus: status,
        adminToken: token,
      );
      if (mounted) {
        setState(() {
          _invoices = _invoices
              .map((item) => item.id == updated.id ? updated : item)
              .toList();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalBilled = _invoices.fold<double>(
      0,
      (total, invoice) => total + invoice.totalAmount,
    );
    final outstanding = _invoices
        .where(
          (invoice) => invoice.paymentStatus == InvoicePaymentStatus.unpaid,
        )
        .fold<double>(0, (total, invoice) => total + invoice.totalAmount);
    return _PageFrame(
      title: 'Billing & Invoices',
      subtitle: 'Review guest charges and payment records.',
      child: Column(
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(36),
              child: CircularProgressIndicator(),
            )
          else if (_error != null)
            _EmptyPanel(
              icon: Icons.cloud_off_outlined,
              title: 'Hindi ma-load ang billing records',
              message: _error!,
            )
          else if (_invoices.isEmpty)
            const _EmptyPanel(
              icon: Icons.receipt_long_outlined,
              title: 'Wala pang invoice',
              message:
                  'Lalabas dito ang invoice kapag may reservation nang naitala.',
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth >= 700
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _BillingSummaryCard(
                      width: width,
                      title: 'Total invoiced',
                      amount: totalBilled,
                      icon: Icons.receipt_long_outlined,
                    ),
                    _BillingSummaryCard(
                      width: width,
                      title: 'Outstanding',
                      amount: outstanding,
                      icon: Icons.pending_actions_outlined,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var index = 0; index < _invoices.length; index++) ...[
                    _InvoiceListRow(
                      invoice: _invoices[index],
                      onPrint: () => _printInvoice(_invoices[index]),
                      onPaymentStatusChanged: (status) =>
                          _changePaymentStatus(_invoices[index], status),
                    ),
                    if (index < _invoices.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printInvoice(BillingInvoice invoice) async {
    final printed = await receipt_print.printInvoiceReceipt(invoice);
    if (!printed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Printing is available in the web app.')),
      );
    }
  }
}

class _BillingSummaryCard extends StatelessWidget {
  const _BillingSummaryCard({
    required this.width,
    required this.title,
    required this.amount,
    required this.icon,
  });

  final double width;
  final String title;
  final double amount;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.blue, size: 28),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  formatPeso(amount),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _InvoiceListRow extends StatelessWidget {
  const _InvoiceListRow({
    required this.invoice,
    required this.onPrint,
    required this.onPaymentStatusChanged,
  });

  final BillingInvoice invoice;
  final VoidCallback onPrint;
  final ValueChanged<InvoicePaymentStatus> onPaymentStatusChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          backgroundColor: AppTheme.blue.withValues(alpha: .1),
          foregroundColor: AppTheme.blue,
          child: const Icon(Icons.receipt_long_outlined),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'INV-${invoice.id} · ${invoice.guestName}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              Text(
                '${invoice.roomName} · ${formatDate(invoice.checkIn)} – ${formatDate(invoice.checkOut)}\n${invoice.paymentMethod.label}${invoice.paymentReference.isEmpty ? '' : ' · Ref: ${invoice.paymentReference}'} · ${invoice.reservationStatus.label}',
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 140,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatPeso(invoice.totalAmount),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              DropdownButton<InvoicePaymentStatus>(
                value: invoice.paymentStatus,
                isDense: true,
                underline: const SizedBox.shrink(),
                onChanged: (status) {
                  if (status != null) onPaymentStatusChanged(status);
                },
                items: const [
                  DropdownMenuItem(
                    value: InvoicePaymentStatus.unpaid,
                    child: Text('Unpaid'),
                  ),
                  DropdownMenuItem(
                    value: InvoicePaymentStatus.paid,
                    child: Text('Paid'),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: onPrint,
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Print receipt'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).hintColor,
              ),
            ),
            const SizedBox(height: 22),
            child,
          ],
        ),
      ),
    ),
  );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
        child: Column(
          children: [
            Icon(icon, size: 42, color: AppTheme.blue),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
