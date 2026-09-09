abstract interface class RuntimeLoopService {
  bool get isRunning;

  void start();

  Future<void> pause();
}
