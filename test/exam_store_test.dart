import 'package:flutter_test/flutter_test.dart';
import 'package:sebat/core/format.dart';
import 'package:sebat/exam/exam_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('parseNet: virgül, çeyrek nete yuvarlama, aralık', () {
    expect(parseNet('32,75', 50), 32.75);
    expect(parseNet('32.8', 50), 32.75);
    expect(parseNet('51', 50), isNull);
    expect(parseNet('-1', 50), isNull);
    expect(parseNet('', 50), isNull);
    expect(numText(32.5), '32.5');
    expect(numText(30), '30');
  });

  test('denemeler tarihe göre sıralı, hedef ve silme', () async {
    SharedPreferences.setMockInitialValues({});
    final s = ExamStore(await SharedPreferences.getInstance());
    await s.setTarget(Exam.yds, 70);
    await s.add(Exam.yds, const Attempt('2026-12-10', [55]));
    await s.add(Exam.yds, const Attempt('2026-11-01', [48.5]));
    await s.add(Exam.ales, const Attempt('2026-12-01', [30, 35.25]));
    expect(s.target(Exam.yds), 70);
    expect(s.target(Exam.ales), isNull);
    expect([for (final a in s.attempts(Exam.yds)) a.date], ['2026-11-01', '2026-12-10']);
    expect(s.attempts(Exam.ales).single.total, 65.25);
    await s.removeAt(Exam.yds, 0);
    expect(s.attempts(Exam.yds).single.total, 55);
  });
}
