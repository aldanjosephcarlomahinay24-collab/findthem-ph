// Share a case: a link back to the live case page, a QR code, and a printable poster.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../platform/printer.dart';
import '../viewmodels/graph_view_model.dart';
import 'ui.dart';

/// The link always opens the live case page, so shared posts never go out of date.
String caseLink(String caseId) {
  final base = Uri.base;
  final origin = base.hasAuthority ? '${base.scheme}://${base.authority}${base.path}' : 'findthem-prototype';
  return '$origin#case-${caseId.split(':').last}';
}

class ShareScreen extends StatefulWidget {
  final GraphViewModel vm;
  final String caseId;
  const ShareScreen({super.key, required this.vm, required this.caseId});
  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.vm.cases[widget.caseId]!;
    final link = caseLink(widget.caseId);
    return Scaffold(
      appBar: brandBar(),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        const PageTitle('Share this case', sub: 'Post it on Facebook or send it in Messenger. The link always shows the latest status.'),
        CardBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Case link', style: TextStyle(fontSize: 13, color: C.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            SelectableText(link, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.primary)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (mounted) setState(() => copied = true);
              },
              icon: Icon(copied ? Icons.check : Icons.copy, size: 18),
              label: Text(copied ? 'Link copied' : 'Copy link'),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        const Text('Printable poster', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('For barangay halls, sari-sari stores and jeepney stops.', style: TextStyle(fontSize: 13.5, color: C.muted)),
        const SizedBox(height: 10),
        Poster(vm: widget.vm, caseId: widget.caseId, link: link),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            if (!printPage()) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Printing works in the web version.')));
            }
          },
          icon: const Icon(Icons.print_outlined, size: 18),
          label: const Text('Print poster'),
        ),
        const SizedBox(height: 8),
        Text('Poster shows only public details. ${c.givenName}\'s reporter is never shown.',
            style: const TextStyle(fontSize: 12, color: C.muted)),
      ]),
    );
  }
}

class Poster extends StatelessWidget {
  final GraphViewModel vm;
  final String caseId;
  final String link;
  const Poster({super.key, required this.vm, required this.caseId, required this.link});

  @override
  Widget build(BuildContext context) {
    final c = vm.cases[caseId]!;
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 78, child: Text(k, style: const TextStyle(fontSize: 12.5, color: C.muted))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.ink))),
          ]),
        );
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: C.danger,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: const Text('MISSING PERSON', textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Anton', fontSize: 30, letterSpacing: 1.5, color: Colors.white)),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.displayName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: C.ink)),
            const SizedBox(height: 8),
            row('Sex, age', '${c.sex == 'M' ? 'Male' : 'Female'}, ${c.age}'),
            if (c.heightCm != null) row('Height', '${c.heightCm} cm'),
            if (c.hair.isNotEmpty) row('Hair', c.hair),
            if (c.marks.isNotEmpty) row('Marks', c.marks),
            if (c.clothing.isNotEmpty) row('Wearing', c.clothing),
            row('Last seen', '${c.barangay}, Cebu City · ${fmtDate(c.lastSeen)}'),
            const Divider(height: 22),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              QrImageView(data: link, size: 108, padding: EdgeInsets.zero, eyeStyle: const QrEyeStyle(color: C.ink), dataModuleStyle: const QrDataModuleStyle(color: C.ink)),
              const SizedBox(width: 14),
              const Expanded(
                child: Text('Seen this person? Scan to report a sighting. In an emergency, call 911.',
                    style: TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600, color: C.ink)),
              ),
            ]),
          ]),
        ),
        Container(
          color: C.navy,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: const Center(child: Wordmark(size: 18, color: Colors.white)),
        ),
      ]),
    );
  }
}
