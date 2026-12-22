import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/order_status.dart';
import '/flutter_flow/flutter_flow_theme.dart';

/// Reçu d'achat : consultable à l'écran et téléchargeable en PDF depuis le
/// détail d'une commande. Il est généré sur l'appareil à partir de la
/// commande et de ses articles (montants enregistrés au paiement).

const _red = PdfColor.fromInt(0xFFE51A1A);
const _grey = PdfColor.fromInt(0xFF6B7280);
const _line = PdfColor.fromInt(0xFFE5E7EB);

/// Un reçu n'existe que pour une commande payée et non annulée / refusée.
bool kitungaHasReceipt(OrdersRecord o) =>
    !OrderStatus.isStopped(o.status);

/// Ouvre le reçu de la commande.
void openKitungaReceipt(BuildContext context, OrdersRecord order) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => KitungaReceiptPage(order: order)),
  );
}

String _money(num v) {
  final s = NumberFormat.decimalPattern('fr').format(v.round());
  // Espace insécable fine -> espace simple (lisible dans toutes les polices).
  return '${s.replaceAll(RegExp(r'[  ]'), ' ')} F';
}

/// Lit les articles et le commerce, puis fabrique le PDF.
Future<Uint8List> buildKitungaReceipt(OrdersRecord o) async {
  final reference = o.orderUniqueReference;
  final items = reference.isEmpty
      ? <OrderItemsRecord>[]
      : await queryOrderItemsRecordOnce(
          queryBuilder: (q) => q.where('order_ref', isEqualTo: reference));
  var shopName = '';
  if (o.sellerRef != null) {
    try {
      shopName = (await UserRecord.getDocumentOnce(o.sellerRef!)).displayName;
    } catch (_) {}
  }

  final regular = pw.Font.ttf(
      await rootBundle.load('assets/google_fonts/Poppins-Regular.ttf'));
  final bold = pw.Font.ttf(
      await rootBundle.load('assets/google_fonts/Poppins-SemiBold.ttf'));
  pw.MemoryImage? logo;
  try {
    logo = pw.MemoryImage(
        (await rootBundle.load('assets/logo/kitunga_logo.png'))
            .buffer
            .asUint8List());
  } catch (_) {}

  final subtotal = items.fold<double>(
      0, (s, i) => s + i.priceAtPurchase * (i.quantity <= 0 ? 1 : i.quantity));
  final fees = o.deliveryFees;
  final total = o.totalAmount > 0 ? o.totalAmount : subtotal + fees;
  final number = o.orderId.isNotEmpty ? o.orderId : reference;
  final date = o.createdAt == null
      ? ''
      : DateFormat('d MMMM y à HH:mm', 'fr').format(o.createdAt!);

  pw.Widget row(String label, String value,
          {bool strong = false, PdfColor? color}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label,
                style: pw.TextStyle(
                    font: strong ? bold : regular,
                    fontSize: strong ? 13 : 10.5,
                    color: strong ? PdfColors.black : _grey)),
            pw.Text(value,
                style: pw.TextStyle(
                    font: strong ? bold : regular,
                    fontSize: strong ? 13 : 10.5,
                    color: color ?? PdfColors.black)),
          ],
        ),
      );

  final doc = pw.Document(title: 'Reçu Kitunga $number', author: 'Kitunga');
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a5,
    margin: const pw.EdgeInsets.all(28),
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    build: (_) => [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null)
            pw.SizedBox(width: 36, height: 36, child: pw.Image(logo)),
          if (logo != null) pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('KITUNGA',
                    style: pw.TextStyle(
                        font: bold, fontSize: 18, color: _red)),
                pw.Text('Achetez. Vivez mieux !',
                    style: pw.TextStyle(
                        font: regular, fontSize: 9, color: _grey)),
              ],
            ),
          ),
          pw.Text('REÇU',
              style: pw.TextStyle(font: bold, fontSize: 20)),
        ],
      ),
      pw.SizedBox(height: 14),
      pw.Divider(color: _line),
      row('Reçu n°', number),
      if (date.isNotEmpty) row('Date', date),
      if (shopName.isNotEmpty) row('Commerce', shopName),
      row('Client', currentUserDisplayName.isNotEmpty
          ? currentUserDisplayName
          : currentUserEmail),
      row('Livraison', [
        if (o.deliveryZone.isNotEmpty) o.deliveryZone,
        if (o.deliveryLocation.trim().isNotEmpty) o.deliveryLocation.trim(),
      ].join(' · ')),
      row('Paiement', 'MTN MoMo'),
      pw.SizedBox(height: 8),
      pw.Divider(color: _line),
      pw.SizedBox(height: 4),
      if (items.isEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          child: pw.Text('Le détail des articles n\'est pas disponible.',
              style: pw.TextStyle(font: regular, fontSize: 10, color: _grey)),
        ),
      for (final i in items)
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(i.itemName,
                        style: pw.TextStyle(font: bold, fontSize: 11)),
                    if (i.options.isNotEmpty)
                      pw.Text(i.options,
                          style: pw.TextStyle(
                              font: regular, fontSize: 9, color: _grey)),
                    pw.Text(
                        '${i.quantity <= 0 ? 1 : i.quantity} × '
                        '${_money(i.priceAtPurchase)}',
                        style: pw.TextStyle(
                            font: regular, fontSize: 9, color: _grey)),
                  ],
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                  _money(i.priceAtPurchase *
                      (i.quantity <= 0 ? 1 : i.quantity)),
                  style: pw.TextStyle(font: bold, fontSize: 11)),
            ],
          ),
        ),
      pw.SizedBox(height: 6),
      pw.Divider(color: _line),
      if (items.isNotEmpty) row('Sous-total', _money(subtotal)),
      row('Livraison', _money(fees)),
      pw.SizedBox(height: 4),
      row('Total payé', _money(total), strong: true, color: _red),
      pw.SizedBox(height: 18),
      pw.Center(
        child: pw.Text('Merci pour votre confiance.',
            style: pw.TextStyle(font: regular, fontSize: 10, color: _grey)),
      ),
    ],
  ));
  return doc.save();
}

/// Page du reçu : aperçu du PDF, avec partage / enregistrement / impression.
class KitungaReceiptPage extends StatefulWidget {
  const KitungaReceiptPage({super.key, required this.order});

  final OrdersRecord order;

  @override
  State<KitungaReceiptPage> createState() => _KitungaReceiptPageState();
}

class _KitungaReceiptPageState extends State<KitungaReceiptPage> {
  late final Future<Uint8List> _bytes = buildKitungaReceipt(widget.order);

  String get _fileName {
    final o = widget.order;
    final ref = o.orderId.isNotEmpty ? o.orderId : o.orderUniqueReference;
    return 'recu-kitunga-${ref.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reçu d\'achat'),
        backgroundColor: theme.secondaryBackground,
        foregroundColor: theme.primaryText,
        elevation: 0,
      ),
      body: FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Impossible de générer le reçu pour le moment. '
                    'Réessayez plus tard.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFFE51A1A)));
          }
          return PdfPreview(
            build: (_) => snap.data!,
            pdfFileName: '$_fileName.pdf',
            initialPageFormat: PdfPageFormat.a5,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            allowPrinting: true,
            allowSharing: true,
            maxPageWidth: 560,
          );
        },
      ),
    );
  }
}
