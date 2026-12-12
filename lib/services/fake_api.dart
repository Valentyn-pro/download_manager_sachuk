import 'dart:math';

class FakeApi {
  FakeApi({this.failureRate = 0.2, Random? random})
      : random = random ?? Random();

  double failureRate;
  final Random random;

  bool shouldFail() => random.nextDouble() < failureRate;

  Future<T> request<T>(T Function() respond, {int delayMs = 800}) async {
    await Future<void>.delayed(Duration(milliseconds: delayMs));
    if (shouldFail()) {
      throw StateError('Сервер недоступний');
    }
    return respond();
  }
}
