import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

// Import untuk PDF dan Printing
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Import untuk Storage Service
import '../services/storage_service.dart';
import '../models/scan_history.dart';

// Import untuk Web Download
import 'package:universal_html/html.dart' as html;

/// =====================
/// App Constants - KAI Theme (Matching Home Screen)
/// =====================
const Color kPrimaryRed = Color.fromARGB(255, 54, 170, 187);
const Color kSecondaryRed = Color.fromARGB(255, 34, 140, 157);
const Color kDarkRed = Color.fromARGB(255, 14, 110, 127);
const Color kLightRed = Color.fromARGB(255, 200, 240, 245);
const Color kBackground = Color(0xFFF8F9FA);
const Color kCardBackground = Color(0xFFFFFFFF);
const Color kTextPrimary = Color(0xFF212121);
const Color kTextSecondary = Color(0xFF757575);
const Color kAccentYellow = Color(0xFFFFC107);
const Color kAccentGreen = Color(0xFF4CAF50);

// Neumorphism Colors
const Color kNeumorphicLight = Color(0xFFF0F0F3);
const Color kNeumorphicDark = Color(0xFFCCCCCF);

const double kDefaultPadding = 20.0;
const double kBorderRadius = 16.0;

const List<Color> qrColors = [
  Colors.white,
  Color(0xFFF5F5F5),
  Color(0xFFFFF3E0),
  Color(0xFFE8F5E9),
  Color(0xFFE1F5FE),
  Color(0xFFF3E5F5),
  Color(0xFFFFEBEE),
];

class QrGeneratorScreen extends StatefulWidget {
  const QrGeneratorScreen({super.key});

  @override
  State<QrGeneratorScreen> createState() => _QrGeneratorScreenState();
}

class _QrGeneratorScreenState extends State<QrGeneratorScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  final ScreenshotController _shareScreenshotController = ScreenshotController();
  String? _qrData;
  Color _qrColor = Colors.white;
  String _inputData = '';
  bool _isGenerated = false;

  // --- Fungsi: Simpan QR ---
  Future<void> _saveQr(String data) async {
    try {
      // Cek duplikasi dengan data yang sudah ada
      final existingQr = await StorageService.getSavedQr();
      if (existingQr.isNotEmpty && existingQr.last.data == data) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("QR sudah ada di daftar tersimpan"),
              backgroundColor: Colors.grey[700],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
        return;
      }

      // Buat objek ScanHistory baru
      final newQr = ScanHistory(
        data: data,
        timestamp: DateTime.now(),
      );

      // Simpan menggunakan StorageService
      await StorageService.saveSavedQr(newQr);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("QR berhasil disimpan"),
            backgroundColor: kAccentGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      debugPrint("Gagal menyimpan QR: $e");
    }
  }

  // --- Fungsi: Simpan ke History ---
  Future<void> _saveToHistory(String data) async {
    try {
      // Cek duplikasi dengan data yang sudah ada
      final existingHistory = await StorageService.getScanHistory();
      if (existingHistory.isNotEmpty && existingHistory.last.data == data) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("Data sudah ada di riwayat"),
              backgroundColor: Colors.grey[700],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
        return;
      }

      // Buat objek ScanHistory baru
      final newHistory = ScanHistory(
        data: data,
        timestamp: DateTime.now(),
      );

      // Simpan menggunakan StorageService
      await StorageService.saveScanHistory(newHistory);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Berhasil disimpan ke riwayat"),
            backgroundColor: kAccentGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      debugPrint("Gagal menyimpan history: $e");
    }
  }

  // --- Fungsi Helper: Loading Dialog ---
  void _showLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: kPrimaryRed, strokeWidth: 3),
              SizedBox(height: 16),
              Text("Memproses...", style: TextStyle(color: kTextPrimary)),
            ],
          ),
        ),
      ),
    );
  }

  // --- Fungsi: Capture & Share ---
  Future<void> _captureAndShare({bool isEmailFriendly = false}) async {
    if (_qrData == null || _qrData!.isEmpty) return;

    final double pixelRatio = MediaQuery.of(context).devicePixelRatio;
    _showLoading();

    try {
      final Uint8List? imageBytes = await _shareScreenshotController.capture(
        pixelRatio: pixelRatio,
      );

      if (!mounted) return;
      Navigator.pop(context);

      if (imageBytes != null) {
        if (kIsWeb) {
          // Untuk Web: Download langsung
          final blob = html.Blob([imageBytes], 'image/png');
          final url = html.Url.createObjectUrlFromBlob(blob);
          final anchor = html.AnchorElement(href: url)
            ..setAttribute('download', 'qr_code_${DateTime.now().millisecondsSinceEpoch}.png')
            ..click();
          html.Url.revokeObjectUrl(url);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text("QR Code berhasil didownload!"),
                backgroundColor: kAccentGreen,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
        } else {
          // Untuk Mobile: Share menggunakan share_plus
          final String shareText = isEmailFriendly
              ? 'Ini QR Code untuk: $_qrData\nDibuat menggunakan QR S&G oleh Muhammad Azzam'
              : 'QR Code untuk: $_qrData\nDibuat dengan QR S&G';

          final String? subject = isEmailFriendly ? 'QR Code dari QR S&G App' : null;

          await Share.share(
            shareText,
            subject: subject,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Gagal memproses gambar QR"),
            backgroundColor: Colors.red[400],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
      debugPrint("Error saat share: $e");
    }
  }

  // --- Fungsi: Generate & Print PDF ---
  Future<void> _generateAndPrintPdf() async {
    if (_qrData == null || _qrData!.isEmpty) return;

    _showLoading();

    try {
      final imageBytes = await _screenshotController.capture(pixelRatio: 3.0);
      if (imageBytes == null) return;

      final pdf = pw.Document();
      final qrImage = pw.MemoryImage(imageBytes);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text('QR Code Generated',
                      style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 20),
                  pw.Image(qrImage, width: 250, height: 250),
                  pw.SizedBox(height: 20),
                  pw.Text('Link/Teks:', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                  pw.Text('$_qrData',
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.center),
                  pw.SizedBox(height: 40),
                  pw.Divider(color: PdfColors.grey300),
                  pw.SizedBox(height: 10),
                  pw.Text('Dibuat melalui: QR S&G App',
                      style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                ],
              ),
            );
          },
        ),
      );

      if (!mounted) return;
      Navigator.pop(context);

      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: 'QR_SNG_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      debugPrint("Error PDF: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: kBackground,
          appBar: AppBar(
            title: const Text(
              'QR Generator',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 0.5),
            ),
            centerTitle: true,
            backgroundColor: kPrimaryRed,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.history, color: Colors.white),
                onPressed: () {
                  // Navigate to history screen if exists
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Header dengan gradien
              Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      kPrimaryRed,
                      kPrimaryRed.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Buat QR Code',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Buat QR Code untuk link atau teks dengan mudah',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Konten utama
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Card QR Code
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Input Field
                            TextField(
                              decoration: InputDecoration(
                                labelText: 'Link atau Teks',
                                labelStyle: const TextStyle(color: kPrimaryRed, fontSize: 14),
                                hintText: 'Masukkan informasi di sini...',
                                prefixIcon: const Icon(Icons.edit_note, color: kPrimaryRed),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: kBackground,
                                contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                              ),
                              maxLines: 2,
                              style: const TextStyle(fontSize: 15),
                              onChanged: (value) => setState(() => _inputData = value),
                            ),

                            const SizedBox(height: 24),

                            // Color Selector
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "Warna Latar Belakang",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: kTextPrimary
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 40,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: qrColors.map((color) => GestureDetector(
                                  onTap: () => setState(() => _qrColor = color),
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 12),
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _qrColor == color ? kPrimaryRed : Colors.grey.shade300,
                                        width: _qrColor == color ? 3 : 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: _qrColor == color
                                        ? const Icon(Icons.check, size: 20, color: kPrimaryRed)
                                        : null,
                                  ),
                                )).toList(),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Generate Button
                            SizedBox(
                              width: double.infinity,
                              child: _buildActionButton(
                                onPressed: () async {
                                  if (_inputData.trim().isNotEmpty) {
                                    setState(() {
                                      _qrData = _inputData.trim();
                                      _isGenerated = true;
                                    });
                                  }
                                },
                                icon: Icons.qr_code,
                                label: 'Generate QR Code',
                                color: kPrimaryRed,
                                isFullWidth: true,
                              ),
                            ),

                            if (_isGenerated) ...[
                              const SizedBox(height: 30),

                              // Animated QR Code Container
                              AnimatedOpacity(
                                opacity: _isGenerated ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 600),
                                child: AnimatedScale(
                                  scale: _isGenerated ? 1.0 : 0.8,
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.elasticOut,
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    child: Screenshot(
                                      controller: _screenshotController,
                                      child: Container(
                                        padding: const EdgeInsets.all(24),
                                        decoration: BoxDecoration(
                                          color: _qrColor,
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: PrettyQrView.data(
                                          data: _qrData!,
                                          decoration: const PrettyQrDecoration(
                                            shape: PrettyQrSmoothSymbol(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 30),

                              // Animated Action Buttons
                              AnimatedSlide(
                                offset: _isGenerated ? Offset.zero : const Offset(0, 1),
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeOut,
                                child: AnimatedOpacity(
                                  opacity: _isGenerated ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 300),
                                  child: Column(
                                    children: [
                                      // Action Buttons Row
                                      Row(
                                        children: [
                                          // PDF Button
                                          Expanded(
                                            child: _buildActionButton(
                                              onPressed: _generateAndPrintPdf,
                                              icon: Icons.picture_as_pdf_rounded,
                                              label: 'PDF',
                                              color: Colors.red[400]!,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          // Share Button
                                          Expanded(
                                            child: _buildActionButton(
                                              onPressed: () => _captureAndShare(isEmailFriendly: false),
                                              icon: Icons.share_rounded,
                                              label: 'Bagikan',
                                              color: kPrimaryRed,
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(height: 16),

                                      // Save Button
                                      SizedBox(
                                        width: double.infinity,
                                        child: _buildActionButton(
                                          onPressed: () async {
                                            await _saveQr(_qrData!);
                                            if (mounted) {
                                              Navigator.pushNamed(context, '/saved');
                                            }
                                          },
                                          icon: Icons.save_rounded,
                                          label: 'Simpan',
                                          color: kAccentGreen,
                                          isFullWidth: true,
                                        ),
                                      ),

                                      const SizedBox(height: 20),

                                      // Clear Button
                                      GestureDetector(
                                        onTap: () => setState(() {
                                          _qrData = null;
                                          _inputData = '';
                                          _qrColor = Colors.white;
                                          _isGenerated = false;
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.refresh, size: 20, color: Colors.grey[600]),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Bersihkan Data',
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Off-screen share layout
        if (_isGenerated)
          Positioned(
            left: -1000,
            top: -1000,
            child: Screenshot(
              controller: _shareScreenshotController,
              child: _buildShareLayout(),
            ),
          ),
      ],
    );
  }

  Widget _buildShareLayout() {
    return Material(
      color: Colors.white,
      child: SizedBox(
        width: 400,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'QR Code Generated',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(24),
              color: _qrColor,
              child: PrettyQrView.data(
                data: _qrData!,
                decoration: const PrettyQrDecoration(
                  shape: PrettyQrSmoothSymbol(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Link/Teks:',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _qrData!,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            const Text(
              'Dibuat melalui: QR S&G App',
              style: TextStyle(
                fontSize: 10,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color color,
    bool isFullWidth = false,
  }) {
    return Container(
      height: 48,
      width: isFullWidth ? double.infinity : null,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: [
            color,
            color.withOpacity(0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white
          )
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildNeumorphicButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color color,
    bool isFullWidth = false,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 48,
        width: isFullWidth ? double.infinity : null,
        decoration: BoxDecoration(
          color: kNeumorphicLight,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: kNeumorphicLight,
              offset: const Offset(-4, -4),
              blurRadius: 12,
            ),
            BoxShadow(
              color: kNeumorphicDark,
              offset: const Offset(4, 4),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
