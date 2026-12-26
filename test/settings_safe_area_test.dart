import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/l18n/locale_text.dart';
import 'package:jhentai/src/model/jh_layout.dart';
import 'package:jhentai/src/pages/setting/advanced/setting_advanced_page.dart';
import 'package:jhentai/src/pages/setting/download/setting_download_page.dart';
import 'package:jhentai/src/pages/setting/read/setting_read_page.dart';
import 'package:jhentai/src/service/log.dart';
import 'package:jhentai/src/service/path_service.dart';
import 'package:jhentai/src/setting/download_setting.dart';
import 'package:jhentai/src/setting/style_setting.dart';

void main() {
  setUp(() {
    downloadSetting.downloadPath = 'downloads'.obs;
    downloadSetting.singleImageSavePath = 'images'.obs;
    pathService.tempDir = Directory('test/empty');
    log.logDirPath = 'test/empty/logs';
  });

  testWidgets('upgrading preserves the layout until orientation-specific layouts are enabled', (tester) async {
    final settings = StyleSetting();
    settings.applyBeanConfig(jsonEncode({
      'themeMode': ThemeMode.system.index,
      'listMode': ListMode.listWithTags.index,
      'layout': LayoutMode.mobileV2.index,
    }));
    expect(settings.layoutFollowOrientation.value, isFalse);
    expect(settings.preferredLayout, LayoutMode.mobileV2);

    settings.layoutFollowOrientation.value = true;
    settings.portraitLayout.value = LayoutMode.mobileV2;
    settings.landscapeLayout.value = LayoutMode.tabletV2;
    final restored = StyleSetting()..applyBeanConfig(settings.toConfigString());
    expect(restored.layoutFollowOrientation.value, isTrue);
    expect(restored.portraitLayout.value, LayoutMode.mobileV2);
    expect(restored.landscapeLayout.value, LayoutMode.tabletV2);
  }, variant: TargetPlatformVariant.only(TargetPlatform.ohos));

  testWidgets('OHOS reader offers gallery switching and volume keys without brightness controls', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 1600);
    addTearDown(Get.reset);
    await tester.pumpWidget(GetMaterialApp(
      translations: LocaleText(),
      locale: const Locale('zh', 'CN'),
      home: SettingReadPage(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('enablePageTurnByVolumeKeys'.tr), findsOneWidget);
    expect(find.text('enableCustomReadBrightness'.tr), findsNothing);
    final toggle = find.widgetWithText(SwitchListTile, 'enableAutoSwitchGallery'.tr);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(toggle.hitTestable(), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.ohos));

  for (final entry in const {
    'restoreTasksAutomatically': SettingDownloadPage(),
    'exportData': SettingAdvancedPage(),
  }.entries) {
    testWidgets('${entry.key} scrolls above the system navigation bar', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(480, 520);
      tester.view.padding = tester.view.viewPadding = const FakeViewPadding(bottom: 48);

      await tester.pumpWidget(MaterialApp(home: entry.value));
      final tile = find.widgetWithText(ListTile, entry.key);
      await tester.scrollUntilVisible(tile, 300);
      await tester.pump();

      final navigationBarTop = tester.view.physicalSize.height - tester.view.padding.bottom;
      expect(tester.getBottomLeft(tile).dy, lessThanOrEqualTo(navigationBarTop));
      expect(find.text(entry.key).hitTestable(), findsOneWidget);
    }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.ohos}));
  }
}
