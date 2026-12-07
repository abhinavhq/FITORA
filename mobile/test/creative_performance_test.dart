import 'package:flutter_test/flutter_test.dart';
import 'package:fitora/core/creative.dart';
import 'package:fitora/core/models.dart';

void main() {
  test('Record engine timings on a synthetic 100-item inventory', () {
    final inventory = [
      for (var i = 0; i < 100; i++)
        Garment(
          id: 'item-$i',
          name: 'Piece $i',
          category: ['shirt', 'trousers', 'sneakers'][i % 3],
          color: ['blue', 'cream', 'black'][i % 3],
          formality: i % 5 + 1,
        ),
    ];
    final searchInventory = [
      for (var i = 0; i < 1000; i++)
        Garment(
          id: "search-$i",
          name: "Piece $i",
          category: ["shirt", "trousers", "sneakers"][i % 3],
          color: ["blue", "cream", "black"][i % 3],
        ),
    ];
    experiment(inventory);
    final experimentUs = <int>[], searchUs = <int>[];
    for (var i = 0; i < 10; i++) {
      final clock = Stopwatch()..start();
      expect(experiment(inventory, seed: i)!.ids.length, 3);
      clock.stop();
      experimentUs.add(clock.elapsedMicroseconds);
      clock.reset();
      clock.start();
      searchFashion('blue shirt', searchInventory, [], const CreativeWorkspace());
      clock.stop();
      searchUs.add(clock.elapsedMicroseconds);
    }
    experimentUs.sort();
    searchUs.sort();
    // Host Dart/test timing only, not Android frame rate or release-browser p95.
    print(
      'Host 100-item experiment: median ${experimentUs[5] / 1000} ms, max ${experimentUs.last / 1000} ms; search 1000-item median ${searchUs[5] / 1000} ms, max ${searchUs.last / 1000} ms',
    );
  });
}
