/// Генерує унікальні ідентифікатори для нових об'єктів (подій, гостей,
/// завдань). Ідентифікатор створюється на клієнті ще до запису, щоб
/// інтерфейс міг показати об'єкт одразу, і стає id документа у Firestore.
abstract final class IdGenerator {
  static int _counter = 0;

  /// Наприклад: `guest-1763650000000-3`.
  static String next(String prefix) {
    _counter++;
    return '$prefix-${DateTime.now().millisecondsSinceEpoch}-$_counter';
  }
}
