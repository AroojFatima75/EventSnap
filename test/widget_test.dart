import 'package:eventsnap/data/demo_repo.dart';
import 'package:eventsnap/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('guest can join with a code and see photos', () async {
    final repo = DemoRepo();
    final event = await repo.joinEvent('ALSR26', 'Hina');
    expect(await repo.photos(event.id), isNotEmpty);
  });

  test('code is read from a join link', () {
    expect(extractCode(joinLink('https://example.com/app/', 'ALSR26')), 'ALSR26');
  });
}
