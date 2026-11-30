# FindThem.ph prototype

Flutter 3.50 / Dart 3.14. Packages: qr_flutter, shared_preferences, web. All people in the data are invented.

## Features
- Residents (no account): report a missing person, report a sighting, search, case page with tracker, share link, QR code and printable poster
- Police moderators (sign in): review queue with reasons for and against, confirm or reject, real verification timer, mark a case found or closed, routing to the station
- Knowledge graph: 8 node types, 9 edge types (Objective 2)
- Engine test: 60 cases and 90 labeled sightings comparing keyword search, attribute scoring and the full engine (Objectives 4 and 5)
- Data is saved in the browser, so it survives a refresh. Firestore is the planned database for the full build.
Barangay PSGC codes and police stations are SAMPLE values: replace with the official PSA list.

## Run
    flutter pub get
    flutter run -d chrome          # the app
    flutter test                   # 12 tests: TC-01 to TC-05, engine test, new features

Moderator login: moderator / findthem2026

## Replay a test case (for screenshots)
Open the web app with ?shot=<name>, e.g. http://localhost:PORT/?shot=tc02_saved
home, tc01_input, tc01_saved, tc01_graph, tc02_input, tc02_saved, tc02_graph,
tc03_queue, tc03_done, tc03_graph, tc04_public, tc04_mod, tc05a, tc05b, tc05c, tc05_after

## Where things are
lib/models/graph.dart                 8 node types (person, case, sighting, barangay,
                                      description, trait, reporter, station), 9 edge types
lib/viewmodels/graph_view_model.dart  validation + every write to the graph
lib/engine/matcher.dart               match score + keyword and attribute baselines
lib/engine/evaluation.dart            synthetic dataset and the three measures
lib/views/                            screens
test/objective2_test.dart             automated TC-01 to TC-05
