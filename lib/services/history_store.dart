import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/scan_record.dart';
import 'skin_classifier.dart';

/// Scan history stored on the phone (works offline).
///
/// Photos are saved as files in the app's private folder, and the list of
/// scans is saved in history.json. Newest scan first.
class HistoryStore {
  HistoryStore._();
  static final HistoryStore instance = HistoryStore._();

  final ValueNotifier<List<ScanRecord>> records = ValueNotifier([]);

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/scans');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _indexFile() async {
    final base = await getApplicationDocumentsDirectory();
    return File('${base.path}/history.json');
  }

  Future<void> load() async {
    try {
      final f = await _indexFile();
      if (!await f.exists()) return;
      final list = jsonDecode(await f.readAsString()) as List;
      final items = list
          .map((e) => ScanRecord.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      records.value = items;
    } catch (e) {
      debugPrint('History load failed: $e');
    }
  }

  Future<void> _save() async {
    final f = await _indexFile();
    await f.writeAsString(
        jsonEncode(records.value.map((r) => r.toJson()).toList()));
  }

  /// Saves a new scan (photo + prediction) and returns it.
  Future<ScanRecord> add(Uint8List imageBytes, Prediction prediction) async {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    final dir = await _dir();
    final file = File('${dir.path}/$id.img');
    await file.writeAsBytes(imageBytes, flush: true);

    final record = ScanRecord(
      id: id,
      createdAt: now,
      labels: List<String>.from(prediction.labels),
      scores: List<double>.from(prediction.scores),
      imagePath: file.path,
    );
    records.value = [record, ...records.value];
    await _save();
    return record;
  }

  /// Adds scans restored from the cloud that are not on the phone yet.
  /// [photos] maps scan id -> thumbnail bytes (if the cloud had one).
  Future<int> importRecords(
      List<ScanRecord> incoming, Map<String, Uint8List> photos) async {
    final known = records.value.map((r) => r.id).toSet();
    final dir = await _dir();
    final added = <ScanRecord>[];
    for (final r in incoming) {
      if (known.contains(r.id)) continue;
      var path = '';
      final bytes = photos[r.id];
      if (bytes != null) {
        final f = File('${dir.path}/${r.id}.img');
        await f.writeAsBytes(bytes, flush: true);
        path = f.path;
      }
      added.add(ScanRecord(
        id: r.id,
        createdAt: r.createdAt,
        labels: r.labels,
        scores: r.scores,
        imagePath: path,
        synced: true,
      ));
    }
    if (added.isEmpty) return 0;
    final all = [...records.value, ...added]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    records.value = all;
    await _save();
    return added.length;
  }

  Future<void> markSynced(String id) async {
    final list = records.value;
    for (final r in list) {
      if (r.id == id) r.synced = true;
    }
    records.value = List.of(list);
    await _save();
  }

  Future<void> delete(String id) async {
    final match = records.value.where((r) => r.id == id).toList();
    for (final r in match) {
      if (r.imagePath.isNotEmpty) {
        final f = File(r.imagePath);
        if (await f.exists()) await f.delete();
      }
    }
    records.value = records.value.where((r) => r.id != id).toList();
    await _save();
  }

  Future<void> clear() async {
    final dir = await _dir();
    if (await dir.exists()) await dir.delete(recursive: true);
    records.value = [];
    await _save();
  }

  /// Reads a scan's photo, or null if it has none.
  Future<Uint8List?> photoOf(ScanRecord r) async {
    if (r.imagePath.isEmpty) return null;
    final f = File(r.imagePath);
    if (!await f.exists()) return null;
    return f.readAsBytes();
  }
}
