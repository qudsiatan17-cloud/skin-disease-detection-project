import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../models/scan_record.dart';
import 'history_store.dart';
import 'settings_store.dart';

/// Firebase backend: anonymous sign-in + scan history in Cloud Firestore.
///
/// Data layout:
///   users/{uid}                 -> profile (language, last active)
///   users/{uid}/scans/{scanId}  -> one scan (date, scores, optional thumbnail)
///
/// Photos are only uploaded when the user turns on "photo backup", and only
/// as a small 256 px JPEG thumbnail stored inside the Firestore document.
/// (Cloud Storage for Firebase now needs the paid Blaze plan, Firestore
/// works on the free Spark plan.)
///
/// If Firebase is not set up (no google-services.json), the app keeps
/// working offline and [available] stays false.
class CloudSync {
  CloudSync._();
  static final CloudSync instance = CloudSync._();

  bool available = false;
  String? setupError;

  /// Short text for the settings screen, e.g. "Synced 3 scans".
  final ValueNotifier<String> status = ValueNotifier('');

  Future<void> init() async {
    try {
      await Firebase.initializeApp();
      available = true;
    } catch (e) {
      available = false;
      setupError = '$e';
      debugPrint('Firebase not available: $e');
    }
  }

  String? get userId =>
      available ? FirebaseAuth.instance.currentUser?.uid : null;

  Future<String?> _signIn() async {
    if (!available) return null;
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
    return auth.currentUser?.uid;
  }

  CollectionReference<Map<String, dynamic>> _scans(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('scans');

  /// Uploads one scan. Returns true on success.
  Future<bool> upload(ScanRecord r) async {
    final s = SettingsStore.instance.settings.value;
    if (!available || !s.cloudBackup) return false;
    try {
      final uid = await _signIn();
      if (uid == null) return false;

      final data = <String, dynamic>{
        'createdAt': Timestamp.fromDate(r.createdAt),
        'label': r.topLabel,
        'topScore': r.topScore,
        'scores': {
          for (var i = 0; i < r.labels.length; i++) r.labels[i]: r.scores[i],
        },
        'model': 'combined_EfficientNetB0',
      };

      if (s.photoBackup) {
        final photo = await HistoryStore.instance.photoOf(r);
        if (photo != null) {
          data['thumbnail'] = await Isolate.run(() => makeThumbnailBase64(photo));
        }
      }

      await _scans(uid).doc(r.id).set(data);
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'lastActive': FieldValue.serverTimestamp(),
        'language': s.language.name,
      }, SetOptions(merge: true));

      await HistoryStore.instance.markSynced(r.id);
      return true;
    } catch (e) {
      debugPrint('Upload failed: $e');
      status.value = 'Error: $e';
      return false;
    }
  }

  /// Starts an upload without waiting for it (used right after a scan).
  void uploadInBackground(ScanRecord r) {
    upload(r).ignore();
  }

  /// Uploads every scan that is not in the cloud yet.
  Future<int> syncAll() async {
    var count = 0;
    for (final r in HistoryStore.instance.records.value) {
      if (!r.synced && await upload(r)) count++;
    }
    status.value = 'Synced $count new scan(s)';
    return count;
  }

  /// Downloads scans saved in the cloud for this user (e.g. after reinstall).
  Future<int> restore() async {
    if (!available) return 0;
    final uid = await _signIn();
    if (uid == null) return 0;

    final snap = await _scans(uid).get();
    final records = <ScanRecord>[];
    final photos = <String, Uint8List>{};
    const labels = ['BCC', 'MEL', 'NEV'];

    for (final doc in snap.docs) {
      final d = doc.data();
      final scoreMap = (d['scores'] as Map?) ?? {};
      final created = d['createdAt'];
      records.add(ScanRecord(
        id: doc.id,
        createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
        labels: labels,
        scores: [
          for (final l in labels) ((scoreMap[l] as num?) ?? 0).toDouble(),
        ],
        imagePath: '',
        synced: true,
      ));
      final thumb = d['thumbnail'];
      if (thumb is String && thumb.isNotEmpty) {
        photos[doc.id] = base64Decode(thumb);
      }
    }
    final added = await HistoryStore.instance.importRecords(records, photos);
    status.value = 'Restored $added scan(s)';
    return added;
  }

  Future<void> deleteScan(String id) async {
    if (!available) return;
    try {
      final uid = userId;
      if (uid == null) return;
      await _scans(uid).doc(id).delete();
    } catch (e) {
      debugPrint('Cloud delete failed: $e');
    }
  }

  /// Deletes every scan of this user from the cloud.
  Future<void> deleteAll() async {
    if (!available) return;
    final uid = await _signIn();
    if (uid == null) return;
    final snap = await _scans(uid).get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }
}

/// Small JPEG (longest side 256 px) as base64, about 10-20 KB.
/// Top-level so it can run in a background isolate.
String makeThumbnailBase64(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return '';
  final small = decoded.width >= decoded.height
      ? img.copyResize(decoded, width: 256)
      : img.copyResize(decoded, height: 256);
  return base64Encode(img.encodeJpg(small, quality: 70));
}
