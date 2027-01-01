// ABOUTME: Unit tests for GamepadBloc command sending, heartbeat replies and disconnection handling
// ABOUTME: Uses a fake BluetoothRepository and a controllable BluetoothBloc instead of real hardware
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart'
    show BluetoothDevice;
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/domain/repositories/bluetooth_repository.dart';
import 'package:makerslab_app/core/domain/usecases/bluetooth/get_bluetooth_data_stream.dart';
import 'package:makerslab_app/core/domain/usecases/bluetooth/send_bluetooth_string.dart';
import 'package:makerslab_app/core/error/failure.dart';
import 'package:makerslab_app/core/presentation/bloc/bluetooth/bluetooth_bloc.dart';
import 'package:makerslab_app/core/presentation/bloc/bluetooth/bluetooth_state.dart';
import 'package:makerslab_app/features/gamepad/presentation/bloc/gamepad_bloc.dart';

class _FakeBluetoothRepository extends Fake implements BluetoothRepository {
  final incoming = StreamController<Either<Failure, Uint8List>>.broadcast();
  final sent = <String>[];
  Future<Either<Failure, void>> Function() onSend =
      () async => const Right(null);

  @override
  Stream<Either<Failure, Uint8List>> get dataStream => incoming.stream;

  @override
  Future<Either<Failure, void>> sendString(String data) {
    sent.add(data);
    return onSend();
  }

  void receive(String data) =>
      incoming.add(Right(Uint8List.fromList(utf8.encode(data))));
}

class _FakeBluetoothBloc extends Fake implements BluetoothBloc {
  _FakeBluetoothBloc(this._state);

  final _controller = StreamController<BluetoothState>.broadcast();
  BluetoothState _state;

  @override
  BluetoothState get state => _state;

  @override
  Stream<BluetoothState> get stream => _controller.stream;

  void change(BluetoothState next) {
    _state = next;
    _controller.add(next);
  }
}

void main() {
  late _FakeBluetoothRepository repository;
  late _FakeBluetoothBloc bluetoothBloc;
  late GamepadBloc bloc;

  GamepadBloc buildBloc() => GamepadBloc(
    getDataStreamUseCase: GetBluetoothDataStreamUseCase(repository: repository),
    sendStringUseCase: SendBluetoothStringUseCase(repository: repository),
    bluetoothBloc: bluetoothBloc,
  );

  GamepadConnected connected() => bloc.state as GamepadConnected;

  setUp(() async {
    repository = _FakeBluetoothRepository();
    bluetoothBloc = _FakeBluetoothBloc(
      BluetoothConnected(const BluetoothDevice(address: '00:00')),
    );
    bloc = buildBloc();
    await pumpEventQueue();
  });

  tearDown(() => bloc.close());

  group('commands', () {
    for (final (id, value) in [(1, 0), (1, 5), (2, 128), (3, 255)]) {
      test('slider $id at $value sends SL$id:$value', () async {
        bloc.add(GamepadSliderChanged(sliderId: id, value: value));
        await pumpEventQueue();

        expect(repository.sent, ['\nSL$id:$value\n']);
        expect(connected().lastSentCommand, 'SL$id:$value');
      });
    }

    test('joystick, button and stop keep their wire format', () async {
      bloc.add(GamepadDirectionChanged(command: 'F01'));
      await pumpEventQueue();
      expect(connected().lastSentCommand, 'F01');

      bloc.add(GamepadButtonPressed(code: 'Y00'));
      await pumpEventQueue();
      expect(connected().lastSentCommand, 'Y00');

      bloc.add(GamepadStopRequested());
      await pumpEventQueue();
      expect(connected().lastSentCommand, 'S00');

      expect(repository.sent, ['F01\n', '\nY00\n', 'S00\n']);
    });

    test('a failed send emits GamepadError', () async {
      repository.onSend = () async => const Left(BluetoothFailure('boom'));
      bloc.add(GamepadSliderChanged(sliderId: 1, value: 10));
      await pumpEventQueue();

      expect((bloc.state as GamepadError).message, 'boom');
    });
  });

  group('while disconnected', () {
    setUp(() async {
      bluetoothBloc.change(BluetoothDisconnected());
      await pumpEventQueue();
    });

    for (final (name, event) in [
      ('slider', GamepadSliderChanged(sliderId: 1, value: 10)),
      ('joystick', GamepadDirectionChanged(command: 'F01')),
      ('button', GamepadButtonPressed(code: 'Y00')),
    ]) {
      test('$name emits an error and sends nothing', () async {
        bloc.add(event);
        await pumpEventQueue();

        expect(bloc.state, isA<GamepadError>());
        expect(repository.sent, isEmpty);
      });
    }

    test('stop is ignored', () async {
      bloc.add(GamepadStopRequested());
      await pumpEventQueue();

      expect(bloc.state, isA<GamepadDisconnected>());
      expect(repository.sent, isEmpty);
    });
  });

  group('connection lost during a send', () {
    for (final (name, result) in <(String, Either<Failure, void>)>[
      ('successful', const Right(null)),
      ('failed', const Left(BluetoothFailure('boom'))),
    ]) {
      test('a $name send leaves the state disconnected', () async {
        final pending = Completer<Either<Failure, void>>();
        repository.onSend = () => pending.future;
        bloc.add(GamepadSliderChanged(sliderId: 1, value: 10));
        await pumpEventQueue();

        bluetoothBloc.change(BluetoothDisconnected());
        await pumpEventQueue();
        pending.complete(result);
        await pumpEventQueue();

        expect(bloc.state, isA<GamepadDisconnected>());
      });
    }

    test('telemetry received during a send is preserved', () async {
      final pending = Completer<Either<Failure, void>>();
      repository.onSend = () => pending.future;
      bloc.add(GamepadSliderChanged(sliderId: 1, value: 10));
      await pumpEventQueue();

      repository.receive('T:25\n');
      await pumpEventQueue();
      pending.complete(const Right(null));
      await pumpEventQueue();

      expect(connected().lastTelemetryLine, 'T:25');
      expect(connected().lastSentCommand, 'SL1:10');
    });
  });

  group('heartbeat', () {
    for (final (name, reply) in [
      ('K without newline', 'K'),
      ('K with newline', 'K\n'),
    ]) {
      test('pulses once on $name', () async {
        repository.receive(reply);
        await pumpEventQueue();

        expect(connected().heartbeatBeat, isTrue);
        expect(connected().lastTelemetryLine, isNull);
      });
    }

    test('separates K from telemetry in the same chunk', () async {
      repository.receive('K\nT:25\n');
      await pumpEventQueue();

      expect(connected().heartbeatBeat, isTrue);
      expect(connected().lastTelemetryLine, 'T:25');
    });

    test('telemetry alone does not pulse', () async {
      repository.receive('T:25\n');
      await pumpEventQueue();

      expect(connected().heartbeatBeat, isFalse);
    });

    testWidgets('sending a ping does not pulse until the device replies', (
      tester,
    ) async {
      final timedBloc = buildBloc();
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      expect(repository.sent, ['P\n']);
      expect((timedBloc.state as GamepadConnected).heartbeatBeat, isFalse);

      repository.receive('K');
      await tester.pump();
      expect((timedBloc.state as GamepadConnected).heartbeatBeat, isTrue);

      unawaited(timedBloc.close());
      await tester.pump();
    });

    testWidgets('a ping failing while connected emits an error', (
      tester,
    ) async {
      repository.onSend = () async => const Left(BluetoothFailure('boom'));
      final timedBloc = buildBloc();
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(timedBloc.state, isA<GamepadError>());

      unawaited(timedBloc.close());
      await tester.pump();
    });

    testWidgets('a ping failing after disconnection does not emit an error', (
      tester,
    ) async {
      final pending = Completer<Either<Failure, void>>();
      repository.onSend = () => pending.future;
      final timedBloc = buildBloc();
      final states = <GamepadState>[];
      final subscription = timedBloc.stream.listen(states.add);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(repository.sent, ['P\n']);

      bluetoothBloc.change(BluetoothDisconnected());
      pending.complete(const Left(BluetoothFailure('boom')));
      await tester.pump();
      await tester.pump();

      expect(states.whereType<GamepadError>(), isEmpty);

      unawaited(subscription.cancel());
      unawaited(timedBloc.close());
      await tester.pump();
    });
  });
}
