import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/assessment/data/models/assessment_result.dart';
import '../isolates/compute_isolates.dart';
import '../memory/memory_manager.dart';
import '../permissions/permission_service.dart';

class ExportedPdfFile {
  const ExportedPdfFile({
    required this.fileName,
    required this.filePath,
  });

  final String fileName;
  final String filePath;
}

class PdfExportException implements Exception {
  const PdfExportException(this.message, {this.isPermissionPermanent = false});

  final String message;
  final bool isPermissionPermanent;
}

/// Orchestrates runtime permission check -> Isolate PDF creation -> local storage
/// persistence -> Android system share sheet.
class PdfExportService {
  PdfExportService({required this._permissionService});

  final PermissionService _permissionService;

  Future<ExportedPdfFile> exportPatientReport(AssessmentResult result) async {
    await _verifyExportPermission();

    final pdfBytes = await generatePatientReportPdfInIsolate(result);

    final sanitizedId = result.patientId
        .replaceAll('#', '')
        .replaceAll(' ', '-')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final date = _formatIsoDate(result.createdAt);
    final fileName = '${sanitizedId}_$date.pdf';

    final filePath = await _writeBytes(fileName, pdfBytes);
    MemoryManager.instance.exportedReportPaths.put(result.patientId, filePath);

    return ExportedPdfFile(fileName: fileName, filePath: filePath);
  }

  Future<ExportedPdfFile> saveAuditReportBytes(Uint8List pdfBytes) async {
    await _verifyExportPermission();

    final now = DateTime.now();
    final date = _formatIsoDate(now);
    final fileName = 'CardioLens-Audit_$date.pdf';
    final filePath = await _writeBytes(fileName, pdfBytes);
    MemoryManager.instance.exportedReportPaths.put('audit_report', filePath);

    return ExportedPdfFile(fileName: fileName, filePath: filePath);
  }

  Future<ExportedPdfFile> exportAuditReport() async {
    await _verifyExportPermission();

    final now = DateTime.now();
    final date = _formatIsoDate(now);
    final pdfBytes = await generateAuditReportPdfInIsolate(
      generatedDate: 'Nov 19, 2026',
    );
    final fileName = 'CardioLens-Audit_$date.pdf';
    final filePath = await _writeBytes(fileName, pdfBytes);
    MemoryManager.instance.exportedReportPaths.put('audit_report', filePath);

    return ExportedPdfFile(fileName: fileName, filePath: filePath);
  }

  Future<void> sharePdf(ExportedPdfFile exported) async {
    final file = File(exported.filePath);
    if (!await file.exists()) {
      throw const PdfExportException('Exported PDF file is no longer available.');
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(exported.filePath, mimeType: 'application/pdf')],
        subject: exported.fileName,
        text: 'CardioLens Report: ${exported.fileName}',
      ),
    );
  }

  Future<void> _verifyExportPermission() async {
    final outcome = await _permissionService.ensureReportExportPermission();
    switch (outcome) {
      case AppPermissionOutcome.granted:
        return;
      case AppPermissionOutcome.denied:
        throw const PdfExportException(
          'Storage permission is required to save PDF reports.',
        );
      case AppPermissionOutcome.permanentlyDenied:
        throw const PdfExportException(
          'Storage permission was permanently denied. Enable it in Settings.',
          isPermissionPermanent: true,
        );
    }
  }

  Future<String> _writeBytes(String fileName, List<int> bytes) async {
    final Directory baseDir = Platform.isAndroid
        ? (await getExternalStorageDirectory() ??
            await getApplicationDocumentsDirectory())
        : await getApplicationDocumentsDirectory();

    final reportsDir = Directory('${baseDir.path}/reports');
    if (!await reportsDir.exists()) {
      await reportsDir.create(recursive: true);
    }

    final file = File('${reportsDir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  String _formatIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
