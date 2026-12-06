import 'package:supabase_flutter/supabase_flutter.dart' show StorageException;
import 'package:flutter_test/flutter_test.dart';
import 'package:andaz_store/services/product_image_cleanup.dart';

const project = 'https://store.supabase.co';
const image = '$project/storage/v1/object/public/product-images/admin/123.jpg';

class Harness {
  List<String> jobs = [], references = [], removed = [];
  bool denied = false,
      emptyRemoval = false,
      offline = false,
      persistenceFails = false;
  late final queue = ImageCleanupQueue(
    projectUrl: project,
    ownerUid: 'admin',
    readPending: () async => List.of(jobs),
    writePending: (value) async {
      if (persistenceFails) throw StateError('Disk full');
      jobs = List.of(value);
    },
    readReferences: () async {
      if (offline) throw StateError('Offline');
      return references;
    },
    removeImage: (path) async {
      if (denied) throw StateError('Denied');
      if (emptyRemoval) return false;
      removed.add(path);
      return true;
    },
  );
}

void main() {
  test(
    'Recovery explains why an image still referenced by a product was kept',
    () async {
      final issues = <String>[];
      final removed = <String>[];
      List<String> jobs = [];
      final queue = ImageCleanupQueue(
        projectUrl: project,
        ownerUid: 'admin',
        readPending: () async => jobs,
        writePending: (value) async {
          jobs = value;
        },
        readReferences: () async => [image],
        removeImage: (path) async {
          removed.add(path);
          return true;
        },
        onIssue: issues.add,
      );
      expect(await queue.stage(image), true);
      expect(await queue.retry(), 0);
      expect(removed, isEmpty);
      expect(issues.single, contains('still uses'));
    },
  );

  test('Reported gallery image is eligible and cleanup removes the old path while preserving replacement', () async {
    const base = 'https://rzbjepevmutsrslgpxye.supabase.co';
    const uid = '27m7IXTzMRaJ88ixFmYC4rM38dY2';
    const old =
        '$base/storage/v1/object/public/product-images/$uid/1796487021933000.jpg';
    const replacement =
        '$base/storage/v1/object/public/product-images/$uid/1796487021933001.jpg';
    List<String> jobs = [];
    final removed = <String>[];
    final queue = ImageCleanupQueue(
      projectUrl: base,
      ownerUid: uid,
      readPending: () async => List.of(jobs),
      writePending: (value) async {
        jobs = List.of(value);
      },
      readReferences: () async => [replacement],
      removeImage: (path) async {
        removed.add(path);
        return true;
      },
    );
    expect(await queue.stage(old), true);
    expect(await queue.retry(), 0);
    expect(removed, ['$uid/1796487021933000.jpg']);
    expect(jobs, isEmpty);
  });

  test(
    'Cleanup failures explain permissions without exposing raw service errors',
    () {
      final error = StorageException('Sensitive diagnostic', statusCode: '403');
      expect(imageCleanupIssue(error), contains('refused'));
      expect(imageCleanupIssue(error), isNot(contains('Sensitive')));
      expect(
        imageCleanupIssue(const FormatException('raw record')),
        contains('imagePath'),
      );
    },
  );

  test('Staged job survives a restart before cleanup but preserves an uncommitted product image', () async {
    final first = Harness();
    expect(await first.queue.stage(image), true);
    expect(first.removed, isEmpty);
    final restarted = Harness()
      ..jobs = first.jobs
      ..references = [image];
    expect(await restarted.queue.retry(), 0);
    expect(restarted.removed, isEmpty);
  });

  test(
    'Only exact project, bucket, uploader and generated filename are eligible',
    () {
      final queue = Harness().queue;
      expect(queue.ownedPath(image), 'admin/123.jpg');
      for (final unsafe in [
        'assets/images/ivory_campaign.png',
        image.replaceFirst('https:', 'http:'),
        image.replaceFirst('store.supabase.co', 'evil.example'),
        image.replaceFirst('product-images', 'other-bucket'),
        image.replaceFirst('/admin/', '/another-user/'),
        image.replaceFirst('123.jpg', '../123.jpg'),
        image.replaceFirst('123.jpg', 'something.png'),
      ]) {
        expect(queue.ownedPath(unsafe), isNull, reason: unsafe);
      }
    },
  );
  test(
    'Deletes only after durable scheduling and successful reference check',
    () async {
      final h = Harness();
      expect(await h.queue.schedule(image), 0);
      expect(h.removed, ['admin/123.jpg']);
      expect(h.jobs, isEmpty);
    },
  );
  test('Bundled and external images are never removed', () async {
    final h = Harness();
    await h.queue.schedule('assets/images/ivory_campaign.png');
    await h.queue.schedule('https://elsewhere.example/picture.jpg');
    expect(h.removed, isEmpty);
  });
  test(
    'Shared images are preserved including URLs with query parameters',
    () async {
      final h = Harness()..references = ['$image?download=1'];
      expect(await h.queue.schedule(image), 0);
      expect(h.removed, isEmpty);
      expect(h.jobs, isEmpty);
    },
  );
  test('Denied and unconfirmed removals stay queued without success', () async {
    final h = Harness()..denied = true;
    expect(await h.queue.schedule(image), 1);
    h
      ..denied = false
      ..emptyRemoval = true;
    expect(await h.queue.retry(), 1);
    expect(h.jobs, ['admin/123.jpg']);
    h.emptyRemoval = false;
    expect(await h.queue.retry(), 0);
  });
  test('Offline reference checks never authorize deletion', () async {
    final h = Harness()..offline = true;
    expect(await h.queue.schedule(image), 1);
    expect(h.removed, isEmpty);
    h.offline = false;
    expect(await h.queue.retry(), 0);
  });
  test(
    'Retry rechecks references after restart and preserves newly shared images',
    () async {
      final old = Harness()..denied = true;
      await old.queue.schedule(image);
      final restarted = Harness()
        ..jobs = old.jobs
        ..references = [image];
      expect(await restarted.queue.retry(), 0);
      expect(restarted.removed, isEmpty);
    },
  );
  test('Invalid persisted paths cannot cause arbitrary deletions', () async {
    final h = Harness()..jobs = ['other-user/123.jpg', '../123.jpg'];
    expect(await h.queue.retry(), 0);
    expect(h.removed, isEmpty);
  });
  test('Failed queue persistence prevents deletion', () async {
    final h = Harness()..persistenceFails = true;
    await expectLater(h.queue.schedule(image), throwsStateError);
    expect(h.removed, isEmpty);
  });
}
