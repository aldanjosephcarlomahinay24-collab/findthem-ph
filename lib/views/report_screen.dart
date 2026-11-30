// Report a missing person. A valid report becomes a Case node and its edges.
import 'package:flutter/material.dart';

import '../data/barangays.dart';
import '../models/graph.dart';
import '../models/records.dart';
import '../viewmodels/graph_view_model.dart';
import 'ui.dart';

class ReportScreen extends StatefulWidget {
  final GraphViewModel vm;
  final CaseInput? initial;
  final bool autoSubmit;
  const ReportScreen({super.key, required this.vm, this.initial, this.autoSubmit = false});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final Map<String, TextEditingController> t;
  String sex = '';
  DateTime? lastSeen;
  Map<String, String> errors = {};
  SaveResult? result;
  bool failed = false;

  static const fields = [
    'givenName', 'surname', 'nickname', 'age', 'height', 'hair', 'marks', 'clothing', 'barangay', 'reporterName', 'reporterPhone'
  ];

  @override
  void initState() {
    super.initState();
    final i = widget.initial ?? CaseInput();
    final v = {
      'givenName': i.givenName, 'surname': i.surname, 'nickname': i.nickname, 'age': i.age, 'height': i.height,
      'hair': i.hair, 'marks': i.marks, 'clothing': i.clothing, 'barangay': i.barangay,
      'reporterName': i.reporterName, 'reporterPhone': i.reporterPhone,
    };
    t = {for (final f in fields) f: TextEditingController(text: v[f])};
    sex = i.sex;
    lastSeen = i.lastSeen;
    if (widget.autoSubmit) WidgetsBinding.instance.addPostFrameCallback((_) => submit());
  }

  void submit() {
    final input = CaseInput(
      givenName: t['givenName']!.text, surname: t['surname']!.text, nickname: t['nickname']!.text,
      sex: sex, age: t['age']!.text, height: t['height']!.text, hair: t['hair']!.text,
      marks: t['marks']!.text, clothing: t['clothing']!.text, barangay: t['barangay']!.text,
      reporterName: t['reporterName']!.text, reporterPhone: t['reporterPhone']!.text, lastSeen: lastSeen,
    );
    final r = widget.vm.submitCase(input);
    setState(() {
      errors = r.errors;
      failed = !r.ok;
      result = r.ok ? r : null;
    });
  }

  void reset() {
    for (final c in t.values) {
      c.clear();
    }
    setState(() {
      sex = '';
      lastSeen = null;
      errors = {};
      result = null;
      failed = false;
    });
  }

  Widget field(String key, String label, {String? hint, TextInputType? type}) => TextField(
        controller: t[key],
        keyboardType: type,
        decoration: InputDecoration(labelText: label, hintText: hint, errorText: errors[key], errorMaxLines: 2),
      );

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    if (result != null) return _success(context, result!);
    return Scaffold(
      appBar: brandBar(),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        PageTitle('Report a missing person', sub: 'Fields marked * are required. About 3 minutes.'),
        const EmergencyNote(),
        const SizedBox(height: 10),
        if (failed)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CardBox(
              color: const Color(0xFFFBEBEB),
              borderColor: const Color(0xFFF1C7C2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.error_outline, color: C.danger, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Not saved. Fix the ${errors.length} field${errors.length > 1 ? 's' : ''} in red. '
                    'Nothing was added to the knowledge graph.',
                    style: const TextStyle(fontSize: 13, color: C.danger, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
          ),
        const StepHeader(1, 'About the person', help: 'Use the name family and friends use.'),
        Row(children: [
          Expanded(child: field('givenName', 'Given name *')),
          const SizedBox(width: 8),
          Expanded(child: field('surname', 'Surname')),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: field('nickname', 'Nickname')),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: sex.isEmpty ? null : sex,
              decoration: InputDecoration(labelText: 'Sex *', errorText: errors['sex']),
              items: const [
                DropdownMenuItem(value: 'M', child: Text('Male')),
                DropdownMenuItem(value: 'F', child: Text('Female')),
              ],
              onChanged: (v) => setState(() => sex = v ?? ''),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: field('age', 'Age *', type: TextInputType.number)),
          const SizedBox(width: 8),
          Expanded(child: field('height', 'Height (cm)', type: TextInputType.number)),
        ]),
        const SizedBox(height: 10),
        field('hair', 'Hair', hint: 'e.g. black, short'),
        const StepHeader(2, 'What they look like', help: 'Give at least a mark or the clothing. Small details help most.'),
        field('marks', 'Marks or distinct features', hint: 'e.g. mole on left cheek, scar, tattoo'),
        const SizedBox(height: 10),
        field('clothing', 'Clothing when last seen', hint: 'e.g. gray hoodie, black shorts'),
        const StepHeader(3, 'Where and when last seen'),
        field('barangay', 'Barangay *', hint: 'e.g. Lahug, Apas, Mabolo'),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            final now = vm.clock();
            final d = await showDatePicker(
                context: context, initialEntryMode: DatePickerEntryMode.input, firstDate: DateTime(2020), lastDate: DateTime(now.year + 1), initialDate: lastSeen ?? now);
            if (d == null || !context.mounted) return;
            final tm = await showTimePicker(context: context, initialEntryMode: TimePickerEntryMode.input, initialTime: TimeOfDay.fromDateTime(lastSeen ?? now));
            setState(() => lastSeen = DateTime(d.year, d.month, d.day, tm?.hour ?? 0, tm?.minute ?? 0));
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Date and time *',
              errorText: errors['lastSeen'],
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(lastSeen == null ? 'Choose date and time' : fmtDate(lastSeen!),
                style: TextStyle(fontSize: 14, color: lastSeen == null ? C.muted : C.ink)),
          ),
        ),
        const StepHeader(4, 'Your contact details', help: 'Private. Only police moderators can see this.'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: field('reporterName', 'Your name *')),
          const SizedBox(width: 8),
          Expanded(child: field('reporterPhone', 'Mobile number *', type: TextInputType.phone)),
        ]),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: submit,
          child: const Text('Submit report'),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text('Knowledge graph now: ${vm.visibleNodeCount} nodes · ${vm.visibleEdgeCount} edges',
              style: const TextStyle(fontSize: 12, color: C.muted)),
        ),
      ]),
    );
  }

  Widget _success(BuildContext context, SaveResult r) {
    final vm = widget.vm;
    final c = vm.cases[r.id]!;
    String label(String id) => vm.nodes[id]!.label;
    return Scaffold(
      appBar: brandBar(),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        PageTitle('Report saved'),
        CardBox(
          color: const Color(0xFFE9F6EF),
          borderColor: const Color(0xFFBFE3CE),
          child: Row(children: [
            const Icon(Icons.check_circle, color: C.ok),
            const SizedBox(width: 10),
            Expanded(
              child: Text('${c.displayName} was added to the knowledge graph. Status: Open.',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: C.ok)),
            ),
          ]),
        ),
        const Section('Nodes created'),
        CardBox(
          child: Column(children: [
            for (final n in r.newNodes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: nodeColor(n.type), shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  SizedBox(width: 84, child: Text(n.type.label, style: const TextStyle(fontSize: 12, color: C.muted))),
                  Expanded(child: Text(n.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                  if (n.isPrivate) const Pill('private', color: C.private),
                ]),
              ),
          ]),
        ),
        const Section('Edges created'),
        CardBox(
          child: Column(children: [
            for (final e in r.newEdges) EdgeRow(edge: e, fromLabel: 'Case', toLabel: label(e.to), isNew: true),
          ]),
        ),
        const SizedBox(height: 8),
        Text('Barangay node: ${c.barangay} (PSGC ${findBarangay(c.barangay)!.psgc}). '
            'Reporter details are stored apart from the public case.',
            style: const TextStyle(fontSize: 12, color: C.muted)),
        const SizedBox(height: 18),
        OutlinedButton(onPressed: reset, child: const Text('File another report')),
      ]),
    );
  }
}
