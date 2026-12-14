# FlowState — AI Usage Log

**Project:** FlowState (original proposal name: FocusNFlow)
**Course:** Mobile Application Development, Georgia State University
**Team:** Snigdha Addagarla and Lakshmi Mokshagna Annam
**Date:** December 13, 2026

---

## 1. Purpose

This document records how AI-assisted tools were used during the planning, development, testing, and documentation of FlowState.

AI tools were used as development and writing assistants. Their suggestions were reviewed and adapted rather than accepted automatically. The team remained responsible for understanding the code, making implementation decisions, testing functionality, and verifying the final application.

## 2. AI Tools Used

| Tool | Purpose |
|---|---|
| Claude | Assistance with selected Flutter/Dart implementation ideas, UI and theme development, testing, and code-related problem-solving. |
| ChatGPT | Assistance with debugging explanations, test planning, project documentation, report editing, and presentation preparation. |

*Only retain tools that were actually used during the project.*

## 3. AI-Assisted Development Tasks

| Task | How AI Was Used | Final Decision |
|---|---|---|
| UI and theme development | Explored starter UI ideas, theme organization, and dark-mode implementation. | Relevant suggestions were reviewed and adapted to the existing Flutter application. |
| AppTheme and Remote Config | Assisted with ideas for theme configuration, color selection, and Remote Config integration. | Selected implementation ideas were incorporated after reviewing the existing application structure. |
| Focus recommendation helper | Assisted with reasoning about focus-duration rules and possible input conditions. | The delivered helper uses deterministic local Dart rules rather than a trained AI model or external AI API. |
| Focus helper testing | Helped identify normal, boundary, and invalid-input test cases. | Relevant cases were adapted into the project's automated tests. |
| Synthetic evaluation | Assisted with structuring a comparison between the focus helper and a fixed 25-minute baseline. | The team used 140 deterministic synthetic scenarios to evaluate the helper's rule behavior. |
| Rooms feature | Assisted with implementation planning and reasoning about room occupancy and status classifications. | The team integrated the selected approach into the Rooms feature. |
| Study planner | Assisted with exploring scheduling logic and test scenarios. | The planner remains a separate scheduling engine and is not presented as a fully integrated application feature. |
| Final report | Helped organize sections, clarify technical explanations, and distinguish completed features from future work. | The team reviewed and edited the report to reflect the actual project scope. |
| Presentation | Helped organize the presentation structure and explain technical concepts clearly. | The team reviewed the material and aligned it with the delivered application. |

## 4. Suggestions Reviewed, Modified, or Rejected

AI-generated suggestions were not automatically accepted.

The team reviewed suggestions against the existing codebase and project requirements. Suggestions that conflicted with existing implementations, introduced unnecessary files, or did not fit the intended application structure were modified or rejected.

During development, the team also encountered situations