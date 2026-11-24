// Submit a sighting. It becomes a Sighting node, then the engine adds matches.
import 'package:flutter/material.dart';

import '../models/graph.dart';
import '../models/records.dart';
import '../viewmodels/graph_view_model.dart';
import 'ui.dart';

class SightingScreen extends StatefulWidget {
  final GraphViewModel vm;
  final SightingInput? initial;
  final bool autoSubmit;
  const SightingScreen({super.key, required this.vm, this.initial, this.autoSubmit = false});
  @override
  State<SightingScreen> createState() => _SightingScreenState();
}

class _SightingScreenState extends State<SightingScreen> {
  late final TextEditingController brgy, age, hair, name, marks, cloth;
  String sex = '';
  DateTime? seenAt;
  Map<String, String> errors = {};
  SaveResult? result;

  @override
  void initState() {
    super.initState();
    final i = widget.initial ?? SightingInput();
    brgy = TextEditingController(text: i.barangay);
    age = TextEditingController(text: i.ageGuess);
    hair = TextEditingController(text: i.hair);
    name = TextEditingController(text: i.nameHeard);
    marks = TextEditingController(text: i.marks);
    cloth = TextEditingController(text: i.clothing);
    sex = i.sex;
    seenAt = i.seenAt;
    if (widget.autoSubmit) WidgetsBinding.instance.addPostFrameCallback((_) => submit());
  }

  void submit() {
    final r = widget.vm.submitSighting(SightingInput(
      barangay: brgy.text, sex: sex, ageGuess: age.text, hair: hair.text, nameHeard: name.text,
      marks: marks.text, clothing: cloth.text, seenAt: seenAt,
    ));
    setState(() {
      errors = r.errors;
      result = r.ok ? r : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (result != null) return _result(result!);
    return Scaffold(
      appBar: AppBar(title: const Text('Report a sighting')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        const EmergencyNote(),
        const SizedBox(height: 10),
        const CardBox(
          color: Color(0xFFEEF3FD),
          borderColor: Color(0xFFD3DEF8),
          child: Text('You do not need to know their name. Tell us where and when, and anything you noticed.',
              style: TextStyle(fontSize: 13, color: C.ink)),
        ),
        const StepHeader(1, 'Where and when you saw them'),
        TextField(controller: brgy, decoration: InputDecoration(labelText: 'Barangay *', errorText: errors['barangay'])),
        const SizedBox(height: 10),
        InkWell(
          onTap: () async {
            final now = widget.vm.clock();
            final d = await showDatePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(now.year + 1), initialDate: seenAt ?? now);
            if (d == null || !mounted) return;
            final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(seenAt ?? now));
            setState(() => seenAt = DateTime(d.year, d.month, d.day, tm?.hour ?? 0, tm?.minute ?? 0));
          },
          child: InputDecorator(
            decoration: InputDecoration(labelText: 'Date and time *', errorText: errors['seenAt'], suffixIcon: const Icon(Icons.schedule, size: 18)),
            child: Text(seenAt == null ? 'Choose date and time' : fmtDate(seenAt!), style: const TextStyle(fontSize: 14)),
          ),
        ),
        const StepHeader(2, 'What you noticed', help: 'Anything helps: a nickname you heard, a mark, the clothes.'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: sex.isEmpty ? null : sex,
              decoration: const InputDecoration(labelText: 'Sex'),
              items: const [
                DropdownMenuItem(value: 'M', child: Text('Male')),
                DropdownMenuItem(value: 'F', child: Text('Female')),
              ],
              onChanged: (v) => setState(() => sex = v ?? ''),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: age, decoration: const InputDecoration(labelText: 'Age guess'))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name or nickname you heard')),
        const SizedBox(height: 10),
        TextField(controller: marks, decoration: InputDecoration(labelText: 'Marks or features', errorText: errors['marks'])),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: hair, decoration: const InputDecoration(labelText: 'Hair'))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: TextField(controller: cloth, decoration: const InputDecoration(labelText: 'Clothing'))),
        ]),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: submit,
                    child: const Text('Submit sighting'),
        ),
      ]),
    );
  }

  Widget _result(SaveResult r) {
    final vm = widget.vm;
    final matches = r.newEdges.where((e) => e.type == EdgeType.possibleMatch).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Sighting saved')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        CardBox(
          color: const Color(0xFFE9F6EF),
          borderColor: const Color(0xFFBFE3CE),
          child: Text(
            'Thank you. Your sighting is in the knowledge graph and ${matches.isEmpty ? 'no open case matched yet' : 'was sent to a police moderator for review'}.',
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: C.ok),
          ),
        ),
        const Section('Edges created'),
        CardBox(
          child: Column(children: [
            for (final e in r.newEdges)
              EdgeRow(edge: e, fromLabel: 'Sighting', toLabel: vm.nodes[e.to]!.label, isNew: true),
          ]),
        ),
        for (final m in matches) ...[
          const Section('Why the engine suggested this case'),
          CardBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(vm.cases[m.to]!.displayName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                Text('${(m.score! * 100).round()}%', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: C.primary)),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final x in m.reasons) Pill(x, color: C.ok, icon: Icons.add),
                for (final x in m.against) Pill(x, color: C.danger, icon: Icons.remove),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }
}
