class LlamaWrapper {
  LlamaWrapper(String modelPath);
  
  Stream<String> get stream => const Stream.empty();
  
  void generate(String prompt) {}
  
  void dispose() {}
}
