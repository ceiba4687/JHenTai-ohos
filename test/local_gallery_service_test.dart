import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/service/local_gallery_service.dart';
import 'package:jhentai/src/service/log.dart';
import 'package:jhentai/src/service/path_service.dart';
import 'package:jhentai/src/setting/download_setting.dart';
import 'package:jhentai/src/utils/read_page_info_util.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';
import 'package:path/path.dart' as p;

class _FailingListDirectory implements Directory {
  final Directory _delegate;
  final Directory _parent;

  _FailingListDirectory(this._delegate, this._parent);

  @override
  Stream<FileSystemEntity> list({bool recursive = false, bool followLinks = true}) {
    return Stream<FileSystemEntity>.error(
      PathNotFoundException(
        path,
        const OSError('系统找不到指定的路径。', 3),
        'Directory listing failed',
      ),
    );
  }

  @override
  Future<bool> exists() => _delegate.exists();

  @override
  String get path => _delegate.path;

  @override
  Directory get parent => _parent;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _WrappingDirectory implements Directory {
  final Directory _delegate;
  final Directory _parent;
  final String _failingDirPath;

  _WrappingDirectory(this._delegate, this._parent, this._failingDirPath);

  @override
  Stream<FileSystemEntity> list({bool recursive = false, bool followLinks = true}) async* {
    await for (final FileSystemEntity entity in _delegate.list(recursive: recursive, followLinks: followLinks)) {
      if (entity is Directory) {
        if (entity.path == _failingDirPath) {
          yield _FailingListDirectory(entity, this);
        } else {
          yield _WrappingDirectory(entity, this, _failingDirPath);
        }
      } else {
        yield entity;
      }
    }
  }

  @override
  Future<bool> exists() => _delegate.exists();

  @override
  String get path => _delegate.path;

  @override
  Directory get parent => _parent;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory tempRoot;

  setUp(() {
    tempRoot = Directory.systemTemp.createTempSync('jhentai_local_gallery_test_');
    Directory(p.join(tempRoot.path, 'logs')).createSync();
    pathService.appSupportDir = tempRoot;
    pathService.appDocDir = tempRoot;
    // Each scan needs its own log directory and initialization future.
    log = LogService();
  });

  tearDown(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (log.logDirPath != null) {
      await log.clear();
    }
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('local reader follows nested folders in both directions without wrapping', () async {
    final previousService = localGalleryService;
    addTearDown(() {
      localGalleryService = previousService;
    });
    localGalleryService = LocalGalleryService();
    final root = p.join(tempRoot.path, 'galleries');
    final first = p.join(root, 'group', 'first');
    final last = p.join(root, 'last');
    for (final path in [first, last]) {
      Directory(path).createSync(recursive: true);
      File(p.join(path, '01.jpg')).writeAsBytesSync([1, 2, 3]);
    }
    downloadSetting.extraGalleryScanPath = [root].obs;
    await localGalleryService.refreshLocalGalleries();

    expect(findAdjacentLocalGallery(first, false), isNull);
    final next = await findAdjacentLocalGallery(first, true)!.loadReadPageInfo();
    expect(next!.galleryTitle, 'last');
    expect(next.initialIndex, 0);
    expect(next.adjacentGalleryFinder!(false)!.title, 'first');
    expect(next.adjacentGalleryFinder!(true), isNull);
  });

  test('refreshLocalGalleries skips failing subdirectory without hanging or leaking errors', () async {
    final Directory scanRoot = Directory(p.join(tempRoot.path, 'extra_scan'))..createSync();
    final Directory validGallery = Directory(p.join(scanRoot.path, 'valid_gallery'))..createSync();
    File(p.join(validGallery.path, '01.jpg')).writeAsBytesSync(<int>[1, 2, 3]);

    final Directory failingParent = Directory(p.join(scanRoot.path, 'nested_parent'))..createSync();
    final Directory failingSubdir = Directory(p.join(failingParent.path, 'failing_subdir'))..createSync();
    final Directory deletedExtraPath = Directory(p.join(tempRoot.path, 'deleted_extra_path'));
    final Directory logsDir = Directory(p.join(tempRoot.path, 'logs'));

    downloadSetting.extraGalleryScanPath = <String>[
      scanRoot.path,
      deletedExtraPath.path,
    ].obs;

    final LocalGalleryService service = LocalGalleryService();

    await IOOverrides.runZoned(
      () async {
        await service.refreshLocalGalleries().timeout(const Duration(seconds: 5));
      },
      createDirectory: (String path) {
        if (path == scanRoot.path) {
          return _WrappingDirectory(scanRoot, tempRoot, failingSubdir.path);
        }
        if (path == deletedExtraPath.path) {
          return deletedExtraPath;
        }
        if (path == logsDir.path) {
          return logsDir;
        }
        throw UnsupportedError('Unexpected Directory($path)');
      },
    );

    expect(service.loadingState, LoadingState.success);
    expect(service.allGalleries.map((g) => g.title), <String>['valid_gallery']);
  });
}
