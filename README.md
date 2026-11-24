# FindThem.ph prototype: Objective 2 (knowledge graph model)

Flutter 3.50 / Dart 3.14. No packages beyond Flutter. All people in the data are invented.
Barangay PSGC codes and police stations are SAMPLE values: replace with the official PSA list.

## Run
    flutter pub get
    flutter run -d chrome          # the app
    flutter test                   # TC-01 to TC-05, all should pass

Moderator login: moderator / findthem2026

## Replay a test case (for screenshots)
Open the web app with ?shot=<name>, e.g. http://localhost:PORT/?shot=tc02_saved
home, tc01_input, tc01_saved, tc01_graph, tc02_input, tc02_saved, tc02_graph,
tc03_queue, tc03_done, tc03_graph, tc04_public, tc04_mod, tc05a, tc05b, tc05c, tc05_after

## Where things are
lib/models/graph.dart                 8 node types (person, case, sighting, barangay,
                                      description, trait, reporter, station), 9 edge types
lib/viewmodels/graph_view_model.dart  validation + every write to the graph
lib/engine/matcher.dart               match score (name/nickname, marks, distance, time)
lib/views/                            screens
test/objective2_test.dart             automated TC-01 to TC-05
