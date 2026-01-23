import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:universal_html/html.dart' as html;

class QrShareHelper {
  static Future<void> shareQr({
    required BuildContext context,
    required String qrData,
    Color backgroundColor = Colors.white,
    bool isEmailFriendly = false,
  }) async {
    final controller = ScreenshotController();
    final pixelRatio = MediaQuery.of(context).devicePixelRatio;

    _showLoading(context);

    try {
      final Uint8List imageBytes = await controller.captureFromWidget(
        _buildShareLayout(qrData, backgroundColor),
        pixelRatio: pixelRatio,
        context: context,
      );

      if (!context.mounted) return;
      Navigator.pop(context);

      if (kIsWeb) {
        final blob = html.Blob([imageBytes], 'image/png');
        final url = html.Url.createObjectUrlFromBlob(blob);
        html.AnchorElement(href: url)
          ..setAttribute('download', 'qr_code_${DateTime.now().millisecondsSinceEpoch}.png')
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        final text = isEmailFriendly
            ? 'Ini QR Code untuk: $qrData\nDibuat dengan QR S&G'
            : 'QR Code untuk: $qrData\nDibuat dengan QR S&G';

        await Share.shareXFiles(
          [
            XFile.fromData(
              imageBytes,
              name: 'qr_code.png',
              mimeType: 'image/png',
            ),
          ],
          text: text,
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gagal membagikan QR Code"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  static Widget _buildShareLayout(String data, Color bgColor) {
    return Material(
      color: Colors.white,
      child: SizedBox(
        width: 400,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'QR Code Generated',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(24),
              color: bgColor,
              child: PrettyQrView.data(
                data: data,
                decoration: const PrettyQrDecoration(
                  shape: PrettyQrSmoothSymbol(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              data,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Dibuat melalui: QR S&G App',
              style: TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  static void _showLoading(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Dialog(
        backgroundColor: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text("Memproses...", style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
