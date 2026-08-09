import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';

class LocalModelService {
  static const String modelUrl = "https://huggingface.co/bartowski/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf";
  static const String modelFileName = "Qwen2.5-1.5B-Instruct-Q4_K_M.gguf";
  
  CancelToken? _cancelToken;

  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<File> get _localFile async {
    final path = await _localPath;
    return File('$path/$modelFileName');
  }

  Future<bool> isModelDownloaded() async {
    final file = await _localFile;
    final exists = await file.exists();
    debugPrint("AI: Checking for model at ${file.path} - Exists: $exists");
    return exists;
  }

  Future<void> downloadModel({
    required Function(double) onProgress,
    required VoidCallback onComplete,
    required Function(String) onError,
  }) async {
    try {
      final file = await _localFile;
      final dio = Dio();
      _cancelToken = CancelToken();
      
      await dio.download(
        modelUrl,
        file.path,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            onProgress(received / total);
          }
        },
      );
      _cancelToken = null;
      onComplete();
    } catch (e) {
      if (CancelToken.isCancel(e as DioException)) {
        onError("Download cancelled");
      } else {
        onError(e.toString());
      }
      _cancelToken = null;
    }
  }

  void cancelDownload() {
    _cancelToken?.cancel("User cancelled");
    _cancelToken = null;
  }

  Future<void> deleteModel() async {
    final file = await _localFile;
    if (await file.exists()) {
      await file.delete();
    }
  }
}
