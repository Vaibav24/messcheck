import 'package:flutter_test/flutter_test.dart';
import 'package:mess_check/data/checklist.dart';
import 'package:mess_check/data/messes.dart';
import 'package:mess_check/models/inspection.dart';

void main() {
  test('checklist has 14 points numbered 1..14 in 6 sections', () {
    expect(checklist.length, 6);
    expect(allItems.map((i) => i.no).toList(), List.generate(14, (i) => i + 1));
    for (final i in allItems) {
      expect(i.titleTa.isNotEmpty && i.detailTa.isNotEmpty, true);
    }
  });

  test('6 messes', () => expect(messes.length, 6));

  test('score + suggested rating', () {
    final insp = Inspection(messId: 'mega', date: '2026-11-28');
    for (final i in allItems) {
      insp.answers[i.no] = true;
    }
    expect(insp.passCount, 14);
    expect(insp.suggestedRating, 'satisfactory');
    insp.answers[5] = false;
    expect(insp.passCount, 13);
    expect(insp.failedItems, [5]);
    expect(insp.suggestedRating, 'action');
    expect(insp.docId, 'mega_2026-11-28');
  });

  test('draft survives a save/load round trip', () {
    final insp = Inspection(messId: 'pg', date: '2026-11-28', studentsFed: '420')
      ..answers[3] = false
      ..notes[3] = 'Phone use during service'
      ..defects.add(Defect(itemNo: 3, defect: 'x', action: 'warned'));
    final back = Inspection.fromDraftJson(insp.toDraftJson());
    expect(back.answers[3], false);
    expect(back.notes[3], 'Phone use during service');
    expect(back.studentsFed, '420');
    expect(back.defects.single.action, 'warned');
  });
}
