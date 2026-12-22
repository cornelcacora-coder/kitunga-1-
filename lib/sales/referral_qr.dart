import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_fonts/google_fonts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Adresse publique des liens commerciaux (Firebase Hosting → /r/{code}).
/// À changer si un domaine propre est relié à l'hébergement.
const kKitungaReferralBase = 'https://kitunga-xtvpe4.web.app';

/// Lien public d'un code commercial.
String kitungaReferralLink(String code) => '$kKitungaReferralBase/r/$code';

/// QR code d'un lien commercial, avec le code en clair dessous (à saisir à
/// l'inscription si le QR ne peut pas être scanné). Noir sur blanc et
/// correction d'erreur moyenne : lisible imprimé sur une affiche.
class KitungaReferralQr extends StatelessWidget {
  const KitungaReferralQr({super.key, required this.code, this.size = 220.0});

  final String code;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(
            data: kitungaReferralLink(code),
            size: size,
            backgroundColor: Colors.white,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            semanticsLabel: 'QR code du lien Kitunga $code',
          ),
          const SizedBox(height: 10.0),
          SelectableText(
            code,
            style: GoogleFonts.poppins(
              color: const Color(0xFF17181C),
              fontSize: 20.0,
              fontWeight: FontWeight.w600,
              letterSpacing: 2.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// PDF à imprimer pour un T-shirt : grand QR code du lien commercial, code en
/// clair (à saisir si le QR ne peut pas être scanné) et nom du commercial.
/// Le QR est dessiné en vectoriel : net à toutes les tailles d'impression.
/// Imprimer à 8 cm de côté au minimum pour un scan fiable.
Future<Uint8List> buildReferralQrPdf({
  required String code,
  String agentName = '',
}) async {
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
  const red = PdfColor.fromInt(0xFFE51A1A);
  const ink = PdfColor.fromInt(0xFF17181C);

  final doc = pw.Document(title: 'QR Kitunga $code', author: 'Kitunga');
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(40),
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
    build: (_) => pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (logo != null) pw.SizedBox(width: 70, height: 70, child: pw.Image(logo)),
        pw.SizedBox(height: 8),
        pw.Text('KITUNGA',
            style: pw.TextStyle(font: bold, fontSize: 34, color: red)),
        pw.Text('Achetez. Vivez mieux !',
            style: pw.TextStyle(font: regular, fontSize: 13, color: ink)),
        pw.SizedBox(height: 30),
        pw.Text('Scannez pour télécharger l\'application',
            style: pw.TextStyle(font: bold, fontSize: 18, color: ink)),
        pw.SizedBox(height: 18),
        pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: red, width: 3),
            borderRadius: pw.BorderRadius.circular(16),
          ),
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(
                errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium),
            data: kitungaReferralLink(code),
            width: 320,
            height: 320,
            drawText: false,
            color: PdfColors.black,
          ),
        ),
        pw.SizedBox(height: 18),
        pw.Text(code,
            style: pw.TextStyle(
                font: bold, fontSize: 28, color: red, letterSpacing: 3)),
        pw.SizedBox(height: 4),
        pw.Text('Code à saisir à l\'inscription',
            style: pw.TextStyle(font: regular, fontSize: 12, color: ink)),
        if (agentName.trim().isNotEmpty) ...[
          pw.SizedBox(height: 22),
          pw.Text('Votre commercial Kitunga',
              style: pw.TextStyle(font: regular, fontSize: 12, color: ink)),
          pw.Text(agentName.trim(),
              style: pw.TextStyle(font: bold, fontSize: 20, color: ink)),
        ],
        pw.SizedBox(height: 28),
        pw.Text('Disponible sur Android et iPhone',
            style: pw.TextStyle(font: regular, fontSize: 12, color: ink)),
      ],
    ),
  ));
  return doc.save();
}

/// Page d'aperçu du QR à imprimer (impression, enregistrement, partage).
class KitungaQrPrintPage extends StatelessWidget {
  const KitungaQrPrintPage({super.key, required this.code, this.agentName = ''});

  final String code;
  final String agentName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR à imprimer')),
      body: PdfPreview(
        build: (_) => buildReferralQrPdf(code: code, agentName: agentName),
        pdfFileName: 'qr-kitunga-${code.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')}.pdf',
        initialPageFormat: PdfPageFormat.a4,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        maxPageWidth: 560,
      ),
    );
  }
}
