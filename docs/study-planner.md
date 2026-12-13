# Study Sequence Planner implementation notes

Pure-Dart deterministic seven-day scheduling engine, kept separate from Firebase and widgets for unit testing.

- Seven-day horizon; weekly availability uses Monday=1 through Sunday=7.
- Accepted group sessions are fixed blocks.
- Tasks split into blocks of at most 90 minutes.
- Scored greedy placement uses deadline urgency, task size and daily-load penalty.
- Deterministic local-search relocation pass reduces workload spread without violating deadlines, availability or fixed blocks.
- Deadline-first earliest-slot baseline and required metrics are exposed.
- Missing availability returns a message and no fabricated schedule.

`test/data/study_planner_cases.json` contains 30 deterministic synthetic scenarios, labeled simulated. It includes light and overloaded weeks, back-to-back deadlines, a large task, empty availability, accepted-session conflicts and due-date ties.

Integration still required: authenticated generateStudyPlan Cloud Function, Firestore persistence, Study Plan UI, and Firebase deployment. This module alone is not an end-to-end deployed planner.
