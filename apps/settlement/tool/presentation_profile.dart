import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roag_settlement/model.dart';
import 'package:roag_settlement/residents.dart';
import 'package:roag_settlement/resident_presentation.dart';

import '../test/reference_resident_presentation.dart';

void main() {
  test('matched standing-slot CPU batches in alternating order', () {
    final rows = <Object>[];
    for (final count in [32, 628]) {
      for (final dynamicInputs in [false, true]) {
        for (var repeat = 0; repeat < 6; repeat++) {
          for (final candidate
              in repeat.isEven ? [false, true] : [true, false]) {
            final people = List.generate(
              count,
              (i) => Resident(
                'person-$i',
                Cell(i % 20, i ~/ 20),
                Activity.socialising,
              ),
            );
            for (var i = 0; i < count ~/ 2; i++) {
              people[i].route.add(const Cell(4, 4));
            }
            final current = ResidentPresentation(),
                reference = ReferenceResidentPresentation();
            void update() {
              if (candidate) {
                current.update(1 / 60, people);
              } else {
                reference.update(1 / 60, people);
              }
            }

            update();
            final watch = Stopwatch()..start();
            for (var frame = 0; frame < 4000; frame++) {
              if (dynamicInputs) {
                people.last.cell = Cell(frame % 20, frame % 11);
              }
              for (var i = 0; i < count ~/ 2; i++) {
                people[i].cell = Cell(frame % 50, i);
              }
              update();
            }
            rows.add({
              'population': count,
              'changingStandingInputs': dynamicInputs,
              'repeat': repeat,
              'candidate': candidate,
              'frames': 4000,
              'elapsedUs': watch.elapsedMicroseconds,
              'slotRefreshes': candidate ? current.slotRefreshes : 4001,
            });
          }
        }
      }
    }
    File(Platform.environment['PRESENTATION_PROFILE_OUT']!)
        .writeAsStringSync(jsonEncode(rows));
  });
}
