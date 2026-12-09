import 'package:control_room/data/storage.dart';
import 'package:control_room/features/seats/seat_registry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps anonymous seat ids and persists local mappings', () async {
    final store = MemoryStorage();
    final registry = SeatRegistry(store);
    await registry.load();

    expect(registry.seats.map((seat) => seat.id), SeatRegistry.seatIds);
    expect(registry.seats.first.label, 'seatA');
    expect(registry.seats.first.hasLaunchTarget, isFalse);

    await registry.configure(
      seatId: 'seatB',
      label: 'My selected app',
      launchUri: 'https://example.com/app',
    );
    await registry.acknowledge('T-04');

    final restored = SeatRegistry(store);
    await restored.load();

    final seatB = restored.seats.singleWhere((seat) => seat.id == 'seatB');
    expect(seatB.label, 'My selected app');
    expect(seatB.launchUri, 'https://example.com/app');
    expect(restored.isAcknowledged('T-04'), isTrue);
    expect(store.values[SeatRegistry.storageKey], contains('"version":1'));
  });

  test('ignores unknown seats and invalid persisted acknowledgement ids', () async {
    final store = MemoryStorage();
    await store.write(
      SeatRegistry.storageKey,
      '{"version":1,"seats":[{"id":"seatZ","label":"bad","launchUri":"https://example.com"}],"acknowledgedTasks":["not-a-task"]}',
    );
    final registry = SeatRegistry(store);
    await registry.load();

    expect(registry.seats, hasLength(12));
    expect(registry.seats.any((seat) => seat.id == 'seatZ'), isFalse);
    expect(registry.isAcknowledged('not-a-task'), isFalse);
  });

  test('rejects an invalid link and never accepts an unknown seat id', () async {
    final registry = SeatRegistry(MemoryStorage());
    await registry.load();

    await expectLater(
      registry.configure(
        seatId: 'seatA',
        label: 'Unsafe',
        launchUri: 'javascript:alert(1)',
      ),
      throwsArgumentError,
    );
    await expectLater(
      registry.configure(
        seatId: 'seatZ',
        label: 'Unknown',
        launchUri: 'https://example.com',
      ),
      throwsArgumentError,
    );
  });

  test('does not persist an acknowledgement before validating its task id', () async {
    final store = MemoryStorage();
    final registry = SeatRegistry(store);
    await registry.load();

    await expectLater(registry.acknowledge('T-4'), throwsArgumentError);
    expect(store.values.containsKey(SeatRegistry.storageKey), isFalse);
  });
}
