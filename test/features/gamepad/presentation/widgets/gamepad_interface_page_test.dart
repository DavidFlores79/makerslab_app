// ABOUTME: Widget tests for the slider button and slider sheet of the connected gamepad view
// ABOUTME: Checks that the button and the sheet follow the light and dark themes with enough contrast
import 'dart:math';
import 'dart:typed_data';

import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart'
    show BluetoothDevice;
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/domain/repositories/bluetooth_repository.dart';
import 'package:makerslab_app/core/domain/usecases/bluetooth/get_bluetooth_data_stream.dart';
import 'package:makerslab_app/core/domain/usecases/bluetooth/send_bluetooth_string.dart';
import 'package:makerslab_app/core/error/failure.dart';
import 'package:makerslab_app/core/presentation/bloc/bluetooth/bluetooth_bloc.dart';
import 'package:makerslab_app/core/presentation/bloc/bluetooth/bluetooth_state.dart';
import 'package:makerslab_app/core/presentation/bloc/heartbeat/heartbeat_bloc.dart';
import 'package:makerslab_app/core/presentation/bloc/heartbeat/heartbeat_state.dart';
import 'package:makerslab_app/di/service_locator.dart';
import 'package:makerslab_app/features/gamepad/presentation/bloc/gamepad_bloc.dart';
import 'package:makerslab_app/features/gamepad/presentation/widgets/gamepad_interface_page.dart';
import 'package:makerslab_app/theme/app_theme.dart';

class _FakeBluetoothRepository extends Fake implements BluetoothRepository {
  @override
  Stream<Either<Failure, Uint8List>> get dataStream =>
      Stream.fromFuture(Future.any([]));

  @override
  Future<Either<Failure, void>> sendString(String data) async =>
      const Right(null);
}

class _FakeBluetoothBloc extends Fake implements BluetoothBloc {
  @override
  final BluetoothState state = BluetoothConnected(
    const BluetoothDevice(address: '00:00'),
  );

  @override
  Stream<BluetoothState> get stream => const Stream.empty();
}

class _FakeHeartbeatBloc extends Fake implements HeartbeatBloc {
  @override
  HeartbeatState get state => const HeartbeatLoaded(isEnabled: true);

  @override
  Stream<HeartbeatState> get stream => const Stream.empty();
}

double _contrast(Color foreground, Color background) {
  final a = Color.alphaBlend(foreground, background).computeLuminance();
  final b = background.computeLuminance();
  return (max(a, b) + 0.05) / (min(a, b) + 0.05);
}

void main() {
  final bluetoothBloc = _FakeBluetoothBloc();
  final sliderButton = find.byIcon(Icons.tune);

  setUp(() {
    final repository = _FakeBluetoothRepository();
    getIt.registerFactory(
      () => GamepadBloc(
        getDataStreamUseCase: GetBluetoothDataStreamUseCase(
          repository: repository,
        ),
        sendStringUseCase: SendBluetoothStringUseCase(repository: repository),
        bluetoothBloc: bluetoothBloc,
      ),
    );
    getIt.registerSingleton<HeartbeatBloc>(_FakeHeartbeatBloc());
  });

  tearDown(() => getIt.reset());

  Future<void> pumpGamepad(WidgetTester tester, ThemeData theme) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider<BluetoothBloc>.value(
        value: bluetoothBloc,
        child: MaterialApp(theme: theme, home: const GamepadInterfacePage()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    // The joystick measures itself 100 ms after its first build.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
  }

  /// Unmounts the page and lets the joystick's layout timers finish.
  Future<void> disposeGamepad(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (name, theme) in [
    ('light', AppTheme.lightTheme()),
    ('dark', AppTheme.darkTheme()),
  ]) {
    testWidgets('slider button contrasts with the $name background', (
      tester,
    ) async {
      await pumpGamepad(tester, theme);

      final glyph = tester.widget<RichText>(
        find.descendant(of: sliderButton, matching: find.byType(RichText)),
      );
      final background =
          tester
              .widget<Material>(
                find
                    .descendant(
                      of: find.byType(Scaffold),
                      matching: find.byType(Material),
                    )
                    .first,
              )
              .color!;

      // WCAG minimum contrast for icons and controls.
      expect(
        _contrast(glyph.text.style!.color!, background),
        greaterThanOrEqualTo(3),
      );

      await disposeGamepad(tester);
    });
  }

  for (final (name, theme) in [
    ('light', AppTheme.lightTheme()),
    ('dark', AppTheme.darkTheme()),
  ]) {
    testWidgets('slider button opens a $name sheet with three sliders', (
      tester,
    ) async {
      await pumpGamepad(tester, theme);

      await tester.tap(sliderButton);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(Slider), findsNWidgets(3));

      final background =
          tester
              .widget<Material>(
                find
                    .descendant(
                      of: find.byType(BottomSheet),
                      matching: find.byType(Material),
                    )
                    .first,
              )
              .color!;
      expect(
        ThemeData.estimateBrightnessForColor(background),
        theme.brightness,
      );

      // WCAG minimum contrast for small text.
      for (final text in ['SL1', 'SL2', 'SL3', '0']) {
        for (final label in tester.widgetList<Text>(find.text(text))) {
          expect(
            _contrast(label.style!.color!, background),
            greaterThanOrEqualTo(4.5),
          );
        }
      }

      await disposeGamepad(tester);
    });
  }
}
