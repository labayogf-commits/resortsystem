import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../models/billing_invoice.dart';
import '../models/reservation.dart';
import 'app_format.dart';

Future<bool> printInvoiceReceipt(BillingInvoice invoice) async {
  final popup = web.window.open('', '_blank', 'width=800,height=900');
  if (popup == null) return false;

  String escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');

  final nights = invoice.checkOut.difference(invoice.checkIn).inDays;
  popup.document.open();
  popup.document.write('''
<!doctype html>
<html><head><meta charset="utf-8"><title>Invoice INV-${escape(invoice.id)}</title>
<style>
  * { box-sizing: border-box; }
  body { margin: 0; padding: 40px; color: #172033; font: 15px Arial, sans-serif; }
  main { max-width: 720px; margin: auto; }
  header { display: flex; justify-content: space-between; align-items: start; border-bottom: 2px solid #173f5f; padding-bottom: 22px; }
  h1 { margin: 0 0 8px; color: #173f5f; font-size: 28px; }
  h2 { margin: 28px 0 12px; font-size: 16px; }
  .muted { color: #687386; }
  .number { text-align: right; }
  .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 24px; margin-top: 24px; }
  .label { display: block; margin-bottom: 5px; color: #687386; font-size: 12px; text-transform: uppercase; }
  table { width: 100%; border-collapse: collapse; margin-top: 24px; }
  th, td { padding: 13px 10px; border-bottom: 1px solid #dce2e9; text-align: left; }
  th:last-child, td:last-child { text-align: right; }
  .total { font-size: 20px; font-weight: bold; }
  footer { margin-top: 44px; text-align: center; color: #687386; font-size: 12px; }
  @media print { body { padding: 0; } }
</style></head><body><main>
  <header><div><h1>Invoice Receipt</h1><div class="muted">Resort booking payment record</div></div>
  <div class="number"><strong>INV-${escape(invoice.id)}</strong><br><span class="muted">${escape(invoice.paymentStatus.name.toUpperCase())}</span></div></header>
  <section class="grid">
    <div><span class="label">Billed to</span><strong>${escape(invoice.guestName)}</strong><br>${escape(invoice.phone)}</div>
    <div><span class="label">Reservation</span><strong>${escape(invoice.roomName)}</strong><br>${invoice.guestCount} guest(s)</div>
    <div><span class="label">Check-in</span>${formatDate(invoice.checkIn)}</div>
    <div><span class="label">Check-out</span>${formatDate(invoice.checkOut)} · $nights night(s)</div>
  </section>
  <table><thead><tr><th>Description</th><th>Amount</th></tr></thead><tbody>
    <tr><td>${escape(invoice.roomName)} stay ($nights night(s))</td><td>${formatPeso(invoice.totalAmount)}</td></tr>
    <tr><td colspan="2" class="total">Total: ${formatPeso(invoice.totalAmount)}</td></tr>
  </tbody></table>
  <section class="grid">
    <div><span class="label">Payment method</span>${escape(invoice.paymentMethod.label)}</div>
    <div><span class="label">Payment reference</span>${escape(invoice.paymentReference.isEmpty ? '—' : invoice.paymentReference)}</div>
    <div><span class="label">Reservation status</span>${escape(invoice.reservationStatus.label)}</div>
  </section>
  <footer>Thank you for choosing our resort.</footer>
</main><script>window.onload = function() { window.focus(); window.print(); };</script></body></html>
'''.toJS);
  popup.document.close();
  return true;
}
