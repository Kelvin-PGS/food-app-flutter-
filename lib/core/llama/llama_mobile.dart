import 'package:llamadart/llamadart.dart';
import 'dart:async';

class LlamaWrapper {
  LlamaEngine? _engine;
  StreamSubscription? _generationSubscription;
  final _controller = StreamController<String>.broadcast();

  LlamaWrapper(String modelPath) {
    _init(modelPath);
  }

  Future<void> _init(String modelPath) async {
    try {
      _engine = LlamaEngine(LlamaBackend());
      await _engine!.loadModel(modelPath);
    } catch (e) {
      print("LLAMA ERROR: Failed to load model: $e");
    }
  }

  Stream<String> get stream => _controller.stream;

  void generate(String prompt) {
    if (_engine == null) return;
    
    _generationSubscription?.cancel();
    _generationSubscription = _engine!.generate(prompt).listen(
      (token) => _controller.add(token),
      onDone: () => _controller.add("[DONE]"),
      onError: (e) => _controller.add("Error: $e"),
    );
  }

  void dispose() {
    _generationSubscription?.cancel();
    _engine?.dispose();
    _controller.close();
  }
}
