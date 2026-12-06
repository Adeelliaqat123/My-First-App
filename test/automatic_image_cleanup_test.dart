import 'product_repository_test.dart' show MemoryProducts;

import 'package:andaz_store/data/demo_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andaz_store/services/product_image_cleanup.dart';

const base = 'https://store.supabase.co';
const oldImage = '$base/storage/v1/object/public/product-images/admin/100.jpg';
const newImage = '$base/storage/v1/object/public/product-images/admin/200.jpg';

class CleanupService implements ImageCleanupService {
  List<String> jobs = [], references = [newImage], removed = [], events = [];
  bool denied = false;
  @override
  String? lastIssue;
  late final queue = ImageCleanupQueue(
    projectUrl: base,
    ownerUid: 'admin',
    readPending: () async => jobs,
    writePending: (value) async {
      jobs = value;
    },
    readReferences: () async => references,
    removeImage: (path) async {
      if (denied) return false;
      removed.add(path);
      events.add('remove');
      return true;
    },
  );
  @override
  Future<bool> prepare(String image) {
    events.add('prepare');
    return queue.stage(image);
  }

  @override
  Future<int> pending() async => jobs.length;
  @override
  Future<int> retry() => queue.retry();
}

class RetryingProducts extends MemoryProducts
    implements ProductCleanupRepository {
  int retryCalls = 0;
  @override
  String? get imageCleanupIssue => null;
  @override
  Future<int> pendingImageCleanup() async => 0;
  @override
  Future<int> retryImageCleanup() async {
    retryCalls++;
    if (retryCalls == 1) throw StateError('Temporarily offline');
    return 0;
  }
}

void main() {
  testWidgets(
    'Admin cleanup automatically retries a failed check without a manual action',
    (tester) async {
      final repository = RetryingProducts();
      final store = DemoStore()..isAdmin = true;
      try {
        store.connectCatalog(repository);
        await tester.pump();
        expect(repository.retryCalls, 1);
        expect(store.pendingImageCleanup, 1);
        await tester.pump(const Duration(seconds: 21));
        expect(repository.retryCalls, 2);
        expect(store.pendingImageCleanup, 0);
      } finally {
        store.dispose();
        await repository.changes.close();
      }
    },
  );

  test('An already-removed public object is confirmed without confusing permission errors for absence', () {
    expect(
      confirmedMissingPublicImage(
        404,
        '{"message":"Object not found","error":"not_found"}',
      ),
      true,
    );
    expect(confirmedMissingPublicImage(400, '{"code":"NoSuchKey"}'), true);
    expect(
      confirmedMissingPublicImage(403, '{"message":"Object not found"}'),
      false,
    );
    expect(
      confirmedMissingPublicImage(404, '{"message":"Unauthorized"}'),
      false,
    );
    expect(confirmedMissingPublicImage(200, 'image bytes'), false);
    expect(confirmedMissingPublicImage(404, '<html>Proxy error</html>'), false);
  });

  test('Committed edit cleans only the retired image and then clears its server task', () async {
    final service = CleanupService();
    final tasks = [
      const RetiredProductImages('product', [oldImage]),
    ];
    final cleanup = AutomaticProductImageCleanup(
      service: service,
      loadTasks: () async => List.of(tasks),
      clearTask: (task) async {
        service.events.add('clear');
        tasks.remove(task);
      },
    );
    expect(await cleanup.run(), 0);
    expect(service.removed, ['admin/100.jpg']);
    expect(service.references, [newImage]);
    expect(service.events, ['prepare', 'remove', 'clear']);
    expect(tasks, isEmpty);
  });
  test('Interrupted replacement resumes from Firestore tasks even after local queue loss', () async {
    final tasks = [
      const RetiredProductImages('product', [oldImage]),
    ];
    final first = CleanupService()..denied = true;
    final failed = AutomaticProductImageCleanup(
      service: first,
      loadTasks: () async => List.of(tasks),
      clearTask: (task) async {
        tasks.remove(task);
      },
    );
    expect(await failed.run(), 1);
    expect(tasks, hasLength(1));
    final restarted = CleanupService(); // No local job survived.
    final resumed = AutomaticProductImageCleanup(
      service: restarted,
      loadTasks: () async => List.of(tasks),
      clearTask: (task) async {
        tasks.remove(task);
      },
    );
    expect(await resumed.run(), 0);
    expect(restarted.removed, ['admin/100.jpg']);
    expect(tasks, isEmpty);
  });
  test(
    'Shared old images are preserved and replacement remains referenced',
    () async {
      final service = CleanupService()..references = [oldImage, newImage];
      final tasks = [
        const RetiredProductImages('product', [oldImage]),
      ];
      expect(
        await AutomaticProductImageCleanup(
          service: service,
          loadTasks: () async => List.of(tasks),
          clearTask: (task) async {
            tasks.remove(task);
          },
        ).run(),
        0,
      );
      expect(service.removed, isEmpty);
      expect(service.references, [oldImage, newImage]);
    },
  );
  test('Details-only edit does not delete the current picture', () async {
    final service = CleanupService();
    expect(
      await AutomaticProductImageCleanup(
        service: service,
        loadTasks: () async => [],
        clearTask: (_) async {},
      ).run(),
      0,
    );
    expect(service.removed, isEmpty);
    expect(service.references, [newImage]);
  });
  test('Failure to load committed tasks prevents storage deletion', () async {
    final service = CleanupService();
    final cleanup = AutomaticProductImageCleanup(
      service: service,
      loadTasks: () async => throw StateError('Offline'),
      clearTask: (_) async {},
    );
    await expectLater(cleanup.run(), throwsStateError);
    expect(service.removed, isEmpty);
  });
}
