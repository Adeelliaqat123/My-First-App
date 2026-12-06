import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show StorageException;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'supabase_service.dart';

/// A committed product change with incomplete, independently retryable cleanup.
class ImageCleanupPending implements Exception {
  const ImageCleanupPending();
}

/// Dependencies are explicit so safety decisions can be tested without clouds.
class ImageCleanupQueue {
  ImageCleanupQueue({
    required this.projectUrl,
    required this.ownerUid,
    required this.readPending,
    required this.writePending,
    required this.readReferences,
    required this.removeImage,
    this.onIssue,
  });
  final String projectUrl, ownerUid;
  final void Function(String)? onIssue;
  final Future<List<String>> Function() readPending;
  final Future<void> Function(List<String>) writePending;
  final Future<List<String>> Function() readReferences;
  final Future<bool> Function(String) removeImage;

  String? ownedPath(String image) {
    final uri = Uri.tryParse(image);
    final project = Uri.parse(projectUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.origin != project.origin) {
      return null;
    }
    final segments = uri.pathSegments;
    if (segments.length != 7 ||
        segments.take(5).join('/') !=
            'storage/v1/object/public/product-images' ||
        segments[5] != ownerUid ||
        !RegExp(r'^\d+\.(png|jpg)$').hasMatch(segments[6])) {
      return null;
    }
    return '$ownerUid/${segments[6]}';
  }

  Future<bool> stage(String image) async {
    final path = ownedPath(image);
    if (path == null) return false;
    final jobs = (await readPending()).toSet()..add(path);
    await writePending(jobs.toList());
    return true;
  }

  Future<int> schedule(String image) async {
    if (!await stage(image)) return (await readPending()).length;
    return retry();
  }

  Future<int> retry() async {
    final jobs = (await readPending()).toSet();
    for (final path in jobs.toList()) {
      // Never trust a persisted queue as permission to delete arbitrary objects.
      if (ownedPath(
            '$projectUrl/storage/v1/object/public/product-images/$path',
          ) !=
          path) {
        jobs.remove(path);
        await writePending(jobs.toList());
        continue;
      }
      try {
        // Fresh server references include hidden products and URL aliases.
        final references = await readReferences();
        if (references.any((image) => ownedPath(image) == path)) {
          jobs.remove(path); // Still used: preserve it, not an error.
          onIssue?.call('Image retained because a product still uses it.');
        } else if (await removeImage(path)) {
          jobs.remove(path);
        } else {
          onIssue?.call(
            'Storage did not confirm deletion. Check the SELECT and DELETE policies, then retry.',
          );
        }
      } catch (error) {
        onIssue?.call(imageCleanupIssue(error));
        // Offline, denied and unconfirmed removals stay queued.
      }
      await writePending(jobs.toList());
    }
    return jobs.length;
  }
}

abstract interface class ImageCleanupService {
  String? get lastIssue;
  Future<bool> prepare(String image);
  Future<int> pending();
  Future<int> retry();
}

class RetiredProductImages {
  const RetiredProductImages(this.productId, this.urls);
  final String productId;
  final List<String> urls;
}

/// Rebuilds local jobs from committed Firestore tasks before every attempt.
class AutomaticProductImageCleanup {
  AutomaticProductImageCleanup({
    required this.service,
    required this.loadTasks,
    required this.clearTask,
  });
  final ImageCleanupService service;
  final Future<List<RetiredProductImages>> Function() loadTasks;
  final Future<void> Function(RetiredProductImages) clearTask;
  Future<int> run() async {
    final tasks = await loadTasks();
    for (final task in tasks) {
      for (final image in task.urls) {
        await service.prepare(image);
      }
    }
    final pending = await service.retry();
    if (pending == 0) {
      for (final task in tasks) {
        await clearTask(task);
      }
    }
    return pending;
  }
}

class ProductImageCleanup implements ImageCleanupService {
  ProductImageCleanup._();
  static final instance = ProductImageCleanup._();
  @override
  String? lastIssue;
  Future<void> _tail = Future<void>.value();
  Future<T> _serial<T>(Future<T> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return next;
  }

  Future<ImageCleanupQueue> _queue() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in required');
    final prefs = await SharedPreferences.getInstance();
    final key =
        'andaz.imageCleanup.${Uri.parse(SupabaseService.projectUrl).host}.$uid';
    Future<void> authorize() async {
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Account changed');
      }
      final admin = await FirebaseFirestore.instance
          .collection('admins')
          .doc(uid)
          .get(const GetOptions(source: Source.server));
      if (admin.data()?['enabled'] != true) {
        throw StateError('Admin access required');
      }
    }

    return ImageCleanupQueue(
      projectUrl: SupabaseService.projectUrl,
      ownerUid: uid,
      onIssue: (issue) => lastIssue = issue,
      readPending: () async => prefs.getStringList(key) ?? [],
      writePending: (jobs) async {
        if (!await prefs.setStringList(key, jobs)) {
          throw StateError('Unable to save cleanup jobs');
        }
      },
      readReferences: () async {
        await authorize();
        final snapshot = await FirebaseFirestore.instance
            .collection('products')
            .get(const GetOptions(source: Source.server));
        return snapshot.docs.map((doc) {
          final image = doc.data()['imagePath'];
          if (image is! String) {
            throw const FormatException('Invalid image reference');
          }
          return image;
        }).toList();
      },
      removeImage: (path) async {
        await authorize();
        final removed = await SupabaseService.client.storage
            .from('product-images')
            .remove([path]);
        if (removed.any((object) => object.name == path)) return true;
        // An earlier request may have removed the file before its response was
        // received. Check the public object, not an RLS-filtered metadata list.
        final url =
            Uri.parse(
              SupabaseService.client.storage
                  .from('product-images')
                  .getPublicUrl(path),
            ).replace(
              queryParameters: {
                'cacheNonce': DateTime.now().microsecondsSinceEpoch.toString(),
              },
            );
        final response = await http
            .get(
              url,
              headers: {'Range': 'bytes=0-0', 'Cache-Control': 'no-cache'},
            )
            .timeout(const Duration(seconds: 15));
        return confirmedMissingPublicImage(response.statusCode, response.body);
      },
    );
  }

  @override
  Future<bool> prepare(String image) =>
      _serial(() async => (await _queue()).stage(image));
  @override
  Future<int> pending() =>
      _serial(() async => (await (await _queue()).readPending()).length);
  Future<int> schedule(String image) =>
      _serial(() async => (await _queue()).schedule(image));
  @override
  Future<int> retry() => _serial(() async {
    lastIssue = null;
    return (await _queue()).retry();
  });
}

bool confirmedMissingPublicImage(int status, String body) {
  if (status != 400 && status != 404) return false;
  try {
    final data = jsonDecode(body);
    return data is Map &&
        (data['code'] == 'NoSuchKey' ||
            (data['message'] == 'Object not found' &&
                data['error'] != 'Unauthorized'));
  } catch (_) {
    return false;
  }
}

String imageCleanupIssue(Object error) {
  if (error is StorageException) {
    if (error.statusCode == '403' || error.statusCode == '401') {
      return 'Storage refused image deletion. Sign in again and check the admin upload-folder policies.';
    }
    return 'Storage could not delete the image. Check your connection and the bucket policies, then retry.';
  }
  if (error is FirebaseException && error.code == 'permission-denied') {
    return 'Firestore refused the image-reference check. Check admin access and product read permissions.';
  }
  if (error is FormatException) {
    return 'A product has invalid image information. Correct its imagePath before retrying cleanup.';
  }
  if (error is StateError) {
    return 'Admin access could not be confirmed. Sign in again with your enabled admin account.';
  }
  return 'Image cleanup could not reach the services. Check your connection and retry.';
}

abstract interface class ProductCleanupRepository {
  String? get imageCleanupIssue;
  Future<int> pendingImageCleanup();
  Future<int> retryImageCleanup();
}
