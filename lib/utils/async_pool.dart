/// Sekin internetda bir sahifa o'nlab so'rovni birdan yubormasligi uchun
/// elementlarni cheklangan parallelizm bilan qayta ishlaydi.
Future<List<R>> mapConcurrent<T, R>(
  Iterable<T> source,
  Future<R> Function(T item) worker, {
  int maxConcurrent = 4,
}) async {
  final items = source.toList(growable: false);
  if (items.isEmpty) return <R>[];

  final results = List<R?>.filled(items.length, null);
  var nextIndex = 0;

  Future<void> runWorker() async {
    while (nextIndex < items.length) {
      final index = nextIndex;
      nextIndex += 1;
      results[index] = await worker(items[index]);
    }
  }

  final workerCount = maxConcurrent.clamp(1, items.length);
  await Future.wait(List.generate(workerCount, (_) => runWorker()));
  return results.cast<R>();
}
