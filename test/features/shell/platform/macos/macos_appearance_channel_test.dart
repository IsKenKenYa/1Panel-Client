import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/shell/platform/macos/macos_appearance_channel.dart';
import 'package:onepanel_client/features/shell/platform/macos/macos_appearance_context_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const codec = StandardMethodCodec();

  test('原生外观变化回调解析为新上下文', () async {
    MacosAppearanceContextModel? received;
    MacosAppearanceChannel.setAppearanceChangedHandler((context) {
      received = context;
    });

    final message = codec.encodeMethodCall(
      const MethodCall('appearanceChanged', <String, Object?>{
        'isDarkMode': true,
        'isHighContrast': false,
        'reduceTransparencyEnabled': true,
        'windowOpaque': true,
        'titlebarTransparent': false,
        'backingScaleFactor': 2.0,
        'preferredGlassBlurSigma': 0.0,
        'preferredSidebarAlpha': 1.0,
        'preferredContentAlpha': 1.0,
      }),
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      MacosAppearanceChannel.channelName,
      message,
      (_) {},
    );

    expect(received, isNotNull);
    expect(received!.reduceTransparencyEnabled, isTrue);
    expect(received!.windowOpaque, isTrue);
    expect(received!.isDarkMode, isTrue);

    MacosAppearanceChannel.setAppearanceChangedHandler(null);
  });
}
