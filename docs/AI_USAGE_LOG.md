# FlowState — AI Usage Log

**Project:** FlowState (original proposal name: FocusNFlow)  
**Course:** Mobile Application Development, Georgia State University  
**Team:** Snigdha Addagarla and Lakshmi Mokshagna Annam  
**Reporting date:** December 13, 2026

## Purpose

This log documents where AI-assisted tools were used during the planning, development support, testing support, and documentation of FlowState. AI-generated suggestions were treated as drafts or assistance, not as proof that a feature worked. The team remained responsible for understanding the code, deciding what to include, checking changes, and testing the application.

## Tools used

| Tool | How it was used |
|---|---|
| Claude | Development assistance for selected UI/theme, Dart logic, test, evaluation, and Rooms-related work, as reviewed by the team. |
| ChatGPT | Writing and editing support for project documentation, presentation material, explanations, and this usage log. |

> Keep this tool list accurate to the tools actually used by the team. If a tool was not used for the project, remove it before submission.

## AI-assisted work and decisions

| Area | AI assistance | Team decision | Human review and verification |
|---|---|---|---|
| Initial UI and theme exploration | Generated or suggested starter UI/theme approaches. | Relevant ideas were considered; unused or unsuitable suggestions and files were not retained. | Compared suggestions with the existing Flutter application and project requirements. |
| App theme and dark mode | Helped explore the AppTheme structure, theme selection, and Remote Config integration. | The team retained the portions that fit the existing application architecture. | Reviewed the resulting code changes and ran the applicable theme tests and static analysis. |
| Focus recommendation helper | Assisted with implementation ideas and edge-case reasoning for the local focus-duration rules. | The final helper uses deterministic Dart rules; it is not a trained machine-learning model and does not call an external AI service. | Reviewed the inputs, outputs, rule behavior, task-duration cap, and user override behavior. |
| Focus helper tests | Suggested test cases for normal inputs, boundaries, and invalid values. | Applicable tests were adapted to the project; generated or conflicting test content was not accepted without review. | Checked the test file and ran the Flutter test suite. |
| Synthetic evaluation | Assisted with structuring a repeatable comparison against a fixed 25-minute baseline. | The team used a deterministic set of 140 synthetic input combinations. | Reviewed the scenario dimensions, metrics, baseline, and expected results in test/ai_eval_test.dart. The results describe rule behavior on synthetic inputs, not student outcomes. |
| Rooms and room-status work | Assisted with implementation planning and reasoning about Live, Stale, Unknown, and Unavailable states. | The team retained the room-status approach and integrated it with the application. | Reviewed occupancy validation and timestamp behavior; ran applicable tests and an Android emulator walkthrough. |
| Study planner | Assisted with design and reasoning for deterministic scheduling approaches and test scenarios. | The planner remains a separate scheduling engine and is not represented as a fully integrated end-user feature. | Reviewed the Dart implementation and selected tests. The 30 synthetic cases are test data; they should not be described as an aggregate benchmark unless that benchmark is run. |
| Final report and presentation | ChatGPT assisted with organizing, editing, and clarifying the report and presentation wording. | The team reviewed the material and retained statements that matched the delivered application and known limitations. | Compared feature claims with the repository, test files, and the team's own development experience. |
| README and project documentation | AI assistance was used to improve structure, readability, and explanations. | Documentation was edited to distinguish implemented features from partial work and future work. | Reviewed the documentation against the repository and corrected claims that could overstate deployment or verification. |

## Examples of suggestions not accepted as-is

The team did not treat every generated suggestion as suitable for the project. Suggestions or generated files that did not fit the existing application structure, conflicted with existing work, or were not required were rejected or revised. AI-generated code was not considered complete merely because it compiled or looked plausible.

## Verification practices

Before accepting AI-assisted work, the team used relevant checks such as:

- Reviewing the changed source files and Git diffs.
- Checking that existing application behavior was not unintentionally replaced.
- Running relevant Flutter unit and widget tests.
- Running flutter analyze.
- Testing selected workflows in the Android emulator.
- Comparing documentation statements with the implementation.
- Identifying limitations where a service, device workflow, or end-to-end behavior had not been verified.

The team recognizes that a passing unit test does not prove live Firebase deployment, push-notification delivery, offline recovery, or multi-device behavior.

## Human ownership and accountability

AI tools did not make final project decisions or independently validate the application. The team was responsible for:

1. Selecting and adapting suggestions.
2. Understanding the code included in the repository.
3. Reviewing changes before integration.
4. Running tests and investigating failures.
5. Deciding which proposed features were feasible within the project timeline.
6. Accurately documenting implemented, partial, and unimplemented features.

Each team member should be prepared to explain and modify the code associated with their actual contribution during the project presentation.

## Limitations of this log

This log records the categories of AI assistance disclosed by the team. It is not a complete prompt-by-prompt transcript. The team should correct any tool, task, decision, or verification entry that does not accurately reflect what was used or personally checked during development.

**Core principle:** AI assisted the development process; the team remained responsible for the submitted code, testing, decisions, and final application.
