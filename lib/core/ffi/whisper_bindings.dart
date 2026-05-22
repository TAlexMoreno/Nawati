import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

final DynamicLibrary _lib = Platform.isAndroid
    ? DynamicLibrary.open('libnawati_whisper.so')
    : DynamicLibrary.process();

typedef InitFunc =
    Pointer<Void> Function(Pointer<Utf8> modelPath, Bool debugMode);
typedef InitFuncDart =
    Pointer<Void> Function(Pointer<Utf8> modelPath, bool debugMode);

typedef TranscribeFunc =
    Pointer<Utf8> Function(Pointer<Void> ctx, Pointer<Float> pcm, Int32 len);
typedef TranscribeFuncDart =
    Pointer<Utf8> Function(Pointer<Void> ctx, Pointer<Float> pcm, int len);

typedef FreeFunc = Void Function(Pointer<Void> ctx);
typedef FreeFuncDart = void Function(Pointer<Void> ctx);

final initWhisper = _lib.lookupFunction<InitFunc, InitFuncDart>(
  'nawati_whisper_init',
);
final transcribeWhisper = _lib
    .lookupFunction<TranscribeFunc, TranscribeFuncDart>(
      'nawati_whisper_transcribe',
    );
final freeWhisper = _lib.lookupFunction<FreeFunc, FreeFuncDart>(
  'nawati_whisper_free',
);
