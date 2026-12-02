import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:owdio/src/core/dsp/levels.dart';
import 'package:owdio/src/core/dsp/pipeline.dart';

/// Runs a [LevelPipeline] on a background isolate.
///
/// Each [process] call transfers exactly one frame with zero copies via
/// [TransferableTypedData]. Only one call may be in flight at a time.
class PipelineIsolate {
  PipelineIsolate._(this._isolate, this._send);

  final Isolate _isolate;
  final SendPort _send;
  Completer<SplLevels>? _pending;

  /// Spawns the worker isolate.
  static Future<PipelineIsolate> spawn({
    int sampleRate = 48000,
    double calibrationOffsetDb = 0.0,
  }) async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(
      _entry,
      [ready.sendPort, sampleRate, calibrationOffsetDb],
    );
    final send = await ready.first as SendPort;
    ready.close();
    return PipelineIsolate._(isolate, send);
  }

  /// Pushes [frame] through the worker pipeline and returns its snapshot.
  ///
  /// Throws [StateError] while a previous call is still in flight.
  Future<SplLevels> process(Float32List frame) {
    if (_pending != null) {
      throw StateError('PipelineIsolate is busy');
    }
    final reply = ReceivePort();
    final completer = Completer<SplLevels>();
    _pending = completer;
    reply.listen((message) {
      reply.close();
      _pending = null;
      completer.complete(message! as SplLevels);
    });
    _send.send([
      TransferableTypedData.fromList([frame]),
      reply.sendPort,
    ]);
    return completer.future;
  }

  /// Updates the worker pipeline's calibration offset.
  ///
  /// Port messages serialize, so this never interleaves with [process].
  Future<void> setCalibrationOffset(double offsetDb) {
    final reply = ReceivePort();
    final done = Completer<void>();
    reply.listen((message) {
      reply.close();
      done.complete();
    });
    _send.send([offsetDb, reply.sendPort]);
    return done.future;
  }

  /// Stops the worker isolate.
  void dispose() {
    _isolate.kill();
  }
}

void _entry(List<Object?> args) {
  final init = args[0]! as SendPort;
  final pipeline = LevelPipeline(
    sampleRate: args[1]! as int,
    calibrationOffsetDb: args[2]! as double,
  );
  final inbox = ReceivePort();
  init.send(inbox.sendPort);
  inbox.listen((message) {
    final parts = message! as List<Object?>;
    final reply = parts[1]! as SendPort;
    final first = parts[0];
    if (first is double) {
      pipeline.calibrationOffsetDb = first;
      reply.send(pipeline.snapshot());
      return;
    }
    final frame = (first! as TransferableTypedData)
        .materialize()
        .asFloat32List();
    pipeline.pushFrame(frame);
    reply.send(pipeline.snapshot());
  });
}
