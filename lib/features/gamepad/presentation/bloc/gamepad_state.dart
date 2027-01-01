// ABOUTME: Gamepad BLoC states representing the connection lifecycle and last sent command.
// ABOUTME: GamepadConnected carries telemetry, a heartbeat pulse toggle, and the last sent command string.

part of 'gamepad_bloc.dart';

abstract class GamepadState {}

class GamepadInitial extends GamepadState {}

class GamepadLoading extends GamepadState {}

/// Estado conectado. Puede contener datos de telemetría opcionales.
/// [heartbeatBeat] alterna entre true/false con cada respuesta 'K' al heartbeat
/// para que la UI pueda detectar el pulso y animar el indicador.
/// [lastSentCommand] último comando enviado al dispositivo (joystick o botón).
class GamepadConnected extends GamepadState {
  final String? lastTelemetryLine;
  final bool heartbeatBeat;
  final String lastSentCommand;
  GamepadConnected({
    this.lastTelemetryLine,
    this.heartbeatBeat = false,
    this.lastSentCommand = 'S00',
  });
}

class GamepadDisconnected extends GamepadState {}

class GamepadError extends GamepadState {
  final String message;
  GamepadError(this.message);
}
