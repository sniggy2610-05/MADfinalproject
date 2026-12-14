# FlowState — Student Productivity & Study Planning App

FlowState is a Flutter-based student productivity application designed to help students organize academic tasks, manage individual focus sessions, discover study spaces, and make more intentional decisions about their study time.

The project combines a Flutter interface, Firebase-backed application services, explainable focus recommendations, and a deterministic study-sequence planning engine.

> **Project status:** This README distinguishes implemented code from features that remain partially integrated, require Firebase deployment, or are planned future work. Code being present does not by itself mean a feature has been deployed or verified in a production environment.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Features](#features)
- [AI and Intelligent Planning](#ai-and-intelligent-planning)
- [Technology Stack](#technology-stack)
- [Application Architecture](#application-architecture)
- [Firebase Integration](#firebase-integration)
- [Data and Security](#data-and-security)
- [Testing and Evaluation](#testing-and-evaluation)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Current Limitations and Future Work](#current-limitations-and-future-work)
- [Team Contributions](#team-contributions)

---

## Project Overview

Students often manage assignments, deadlines, study sessions, and campus study spaces across multiple applications. FlowState aims to bring several of these activities into one place.

The application focuses on four areas:

1. **Task management** — create, update, organize, and complete academic tasks.
2. **Focus management** — create timed individual study sessions and track progress.
3. **Study-space awareness** — view room information, capacity, reported occupancy, and occupancy freshness.
4. **Intelligent study support** — receive explainable focus-duration suggestions and generate study sequences using a deterministic scheduling engine.

---

## Features

### 1. Authentication

FlowState integrates Firebase Authentication for account access.

The project includes authentication workflows for account access, including email/password authentication. Google sign-in integration is also part of the Firebase setup. The exact providers available at runtime depend on Firebase Console configuration and platform-specific setup.

### 2. Task Management

The Tasks section allows students to manage academic responsibilities.

Implemented task workflows include:

- Create tasks.
- View task details.
- Edit task information.
- Mark tasks as completed.
- Delete tasks.
- Store task information in the user's Firestore data.
- Associate task records with the authenticated user.

Task records are organized under individual user accounts.

### 3. Focus Sessions and Persistent Countdown Timer

The Focus section supports individual study sessions.

Implemented functionality includes:

- Create and manage focus sessions.
- Start a countdown.
- Pause and resume the countdown.
- Persist remaining time and timer state.
- Reconstruct elapsed time using saved timestamps.
- Leave and reopen the timer without relying only on an in-memory countdown.
- Complete a session.
- Edit or delete focus sessions.
- View completed sessions.

The timer state is stored through the Firebase service layer so it can be restored after navigating away or reopening the session.

**Scope clarification:** The current timer is an individual focus timer. A synchronized multi-user shared timer is not implemented.

### 4. Study Room Discovery and Occupancy Reporting

The Rooms section displays study-room information stored in Cloud Firestore.

Room information includes:

- Room name.
- Building or location.
- Maximum capacity.
- Reported occupancy.
- Last occupancy update.
- Availability status.

The room-status logic distinguishes four states:

| Status | Meaning |
|---|---|
| Live | A recent occupancy report is available. |
| Stale | The last occupancy report is older than the freshness threshold. |
| Unknown | No occupancy report is available. |
| Unavailable | The room is marked unavailable. |

The Rooms page supports:

- Viewing room records.
- Reporting updated occupancy.
- Validating reported occupancy against room capacity.
- Updating the report timestamp.
- Displaying the current room status.
- Adding demonstration room records when the collection is empty.

The repository includes sample room data for demonstrating live, stale, unknown, and unavailable states.

**Scope clarification:** Room discovery and occupancy reporting are implemented, but this does not provide verified real-time physical occupancy sensors. Occupancy values are user-reported data.

### 5. Alerts and Notifications

The application includes an Alerts section and Firebase notification integration.

The repository contains:

- In-app notification records.
- Notification streams.
- Read/unread state handling.
- Device messaging-token registration.
- A Cloud Function triggered when a task is created.
- A Cloud Function triggered when a task is completed.
- An announcement-triggered notification function.

Push-notification delivery requires valid platform credentials, deployed Cloud Functions, and device-level testing. An in-app notification record and a successfully delivered device push are separate outcomes.

### 6. Task Image Storage

The Firebase Storage integration supports task-photo uploads.

The Storage rules restrict access to the authenticated owner and validate supported image types and file size.

The current rules allow JPEG, PNG, and WebP images up to 5 MB under the user's task-photo storage path.

Actual upload and retrieval behavior should be verified against the configured Firebase project and target device.

### 7. Settings and Firebase Configuration

The application includes a Settings area and code paths for Firebase configuration services.

The repository includes integration points for:

- Remote Config.
- Analytics.
- Crashlytics.

Remote Config parameters represented in the project include:

| Parameter | Intended purpose |
|---|---|
| focus_enabled | Controls availability of the focus feature. |
| focus_theme | Selects the application theme. |
| focus_length | Provides a configurable focus-length value. |

These services require the corresponding Firebase Console configuration and platform setup. Their presence in the code should not be interpreted as proof that every live console workflow has been verified.

---

## AI and Intelligent Planning

FlowState contains two separate intelligent components:

1. A personalized focus-duration recommendation helper.
2. A seven-day study-sequence planning engine.

Both use deterministic, explainable logic implemented locally in Dart. They should not be described as trained machine-learning models or generative AI systems.

### 1. Personalized Focus Recommendation

The focus recommendation helper suggests a study-session duration based on:

- Estimated task duration.
- Student-reported energy level.
- Number of tasks completed that day.

The recommendation is calculated locally. These inputs do not need to be sent to an external AI API.

#### Recommendation rules

| Condition | Suggested duration |
|---|---:|
| Low energy (levels 1–2) | 15 minutes |
| Medium energy (level 3) | 25 minutes |
| High energy (levels 4–5) | 40 minutes |
| Four or more completed tasks | Reduce the suggestion by 5 minutes |
| Task estimate shorter than the suggestion | Cap the suggestion at the task estimate |

The method is labeled **Local rules v1**. The suggestion is advisory and can be overridden by the user.

#### Baseline and evaluation

The baseline always recommends a 25-minute focus block.

The repository contains a reproducible test with 140 synthetic scenarios, generated from:

- 7 task-duration values.
- 5 energy levels.
- 4 completed-task counts.

The test compares the helper and baseline using:

- Task-duration overshoot.
- Low-energy overload.
- Mean suggested duration.
- Number of scenarios where the helper returns the same duration as the baseline.

The test encodes these expected comparison results:

| Metric | Fixed 25-minute baseline | Focus helper |
|---|---:|---:|
| Task-duration overshoots | 40 / 140 | 0 / 140 |
| Low-energy overloads | 56 / 56 | 0 / 56 |
| Mean suggested duration | 25 minutes | Calculated by the test |
| Same recommendation as baseline | — | 10 / 140 |

These are test expectations in the repository. Run the test suite to confirm the results in the current development environment before reporting them as a completed test run.

**Failure case:** A student with low reported energy may still have an urgent or difficult task that requires a longer focus block. The recommendation is therefore not a substitute for student judgment. The user can override it.

### 2. Seven-Day Study Sequence Planner

The project also includes a separate deterministic study-planning engine in **lib/src/study_planner.dart**.

The planner accepts:

- Academic tasks.
- Task deadlines.
- Estimated task durations.
- Weekly availability windows.
- Fixed study blocks or accepted sessions.

#### Scheduling approach

The engine includes:

1. Deadline-aware task prioritization.
2. Greedy placement of study blocks.
3. Workload penalties.
4. A local-search rebalancing pass.
5. A deadline-first earliest-slot baseline for comparison.

Generated study blocks are limited to 90 minutes. The planner tracks scheduling outcomes and exposes metrics for comparison.

#### Planner metrics

The implementation includes:

- On-time completion rate.
- Scheduling conflict count.
- Workload balance.
- Total scheduled minutes.
- Unscheduled tasks.
- Input feasibility.

The planner respects the supplied availability windows and fixed blocks. If required availability information is missing, it returns an infeasible result and leaves work unscheduled rather than inventing a schedule.

#### Synthetic scenarios

The repository contains 30 deterministic synthetic planner scenarios in **test/data/study_planner_cases.json**.

The data is simulated and does not contain real student records. The scenarios are intended to cover different workload and availability conditions, including lighter and overloaded weeks, deadline constraints, and missing availability.

**Implementation status:** The planner engine, deadline-first baseline, metrics, synthetic scenario data, and selected unit tests are present. A complete integrated Study Plan interface, end-to-end Firestore persistence for generated plans, and an aggregate benchmark executing all 30 scenarios remain future integration and evaluation work.

---

## Technology Stack

### Frontend

- Flutter
- Dart
- Material Design
- Android Studio

### Backend and Cloud Services

- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Firebase Cloud Messaging
- Firebase Cloud Functions
- Firebase Remote Config
- Firebase Analytics
- Firebase Crashlytics

### Development and Testing

- Git and GitHub
- Flutter Test
- Dart
- Node.js 22
- Firebase CLI
- FlutterFire CLI

---

## Application Architecture

FlowState uses a Flutter frontend with a shared Firebase service layer and separate Dart modules for its recommendation, scheduling, and room-status logic.

### Frontend

The Flutter application contains the user-facing workflows for:

- Authentication.
- Task management.
- Focus-session management.
- Countdown timer interaction.
- Room discovery and occupancy reporting.
- Alerts.
- Settings.

### Service layer

**lib/src/firebase_services.dart** centralizes Firebase operations used by the application, including authentication, task and session data, room data, notifications, and configuration-related operations.

### Intelligent logic

| File | Responsibility |
|---|---|
| lib/src/ai_helper.dart | Explainable focus-duration recommendations |
| lib/src/study_planner.dart | Seven-day study-sequence scheduling |
| lib/src/room_status.dart | Room occupancy-status classification |

### Cloud Functions

The Firebase Functions code contains Firestore-triggered workflows:

- onTaskCreated
- onTaskCompleted
- onAnnouncementCreated

These functions create in-app notifications and, where configured, send push notifications.

---

## Firebase Integration

Firebase provides the application's authentication, cloud data, storage, notification, and configuration infrastructure.

| Firebase service | Application use |
|---|---|
| Authentication | User account access |
| Cloud Firestore | Tasks, focus sessions, rooms, notifications, and device records |
| Cloud Storage | Task image storage |
| Cloud Messaging | Device tokens and push-notification integration |
| Cloud Functions | Task and announcement notification triggers |
| Remote Config | Configurable application values |
| Analytics | Application event integration |
| Crashlytics | Crash-reporting integration |

### Firestore data organization

The intended data organization includes:

~~~
users/
  {uid}/
    tasks/
      {taskId}
    sessions/
      {sessionId}
    devices/
      {deviceId}
    notifications/
      {notificationId}

rooms/
  {roomId}

announcements/
  {announcementId}
~~~

Tasks, focus sessions, device records, and notifications are organized under the relevant user. Rooms are stored in a shared collection for signed-in users.

### Cloud Functions workflows

**Task creation**

1. A user creates a task.
2. The task is saved in Firestore.
3. onTaskCreated detects the new document.
4. The function creates an in-app notification record.

**Task completion**

1. A user marks a task as completed.
2. Firestore records the update.
3. onTaskCompleted detects the transition to completed.
4. The function creates an in-app notification.
5. Registered device tokens are used for push delivery when the messaging configuration is available.

**Announcement creation**

1. An announcement document is created.
2. onAnnouncementCreated detects the document.
3. The function sends a notification to the announcements topic.

Deployment, platform credentials, and live delivery must be verified separately.

---

## Data and Security

The repository includes Firestore and Storage security rules intended to protect user data.

Security measures represented in the rules include:

- Authentication-required access to protected data.
- Per-user access to task and session records.
- Owner-restricted task-photo storage.
- File-size and content-type validation for uploads.
- Validation of task and session fields.
- Occupancy validation against room capacity.
- Restrictions on client-created notification records.
- Read-status updates restricted to the notification owner.
- Administrative checks for announcement creation.

Focus recommendations are computed locally. The synthetic planner scenarios do not contain real student data.

**Important:** Review and deploy the rules to the intended Firebase project, then test both allowed and denied access. Code in the repository alone does not establish that the live Firebase project is configured securely.

Never commit service-account private keys, admin credentials, APNs keys, or other secrets.

---

## Testing and Evaluation

The repository includes automated tests for independent application components.

### Focus recommendation tests

- **test/focus_advice_test.dart**
  - Energy-level recommendations.
  - Completed-task adjustment.
  - Task-duration caps.
  - Invalid input handling.
  - Explanation and method label.

- **test/ai_eval_test.dart**
  - Reproducible 140-scenario comparison.
  - Comparison with the fixed 25-minute baseline.
  - Overshoot and low-energy overload metrics.
  - Failure-case coverage.

### Study planner tests

- **test/study_planner_test.dart**
  - Presence of the 30 synthetic scenarios.
  - Maximum study-block duration.
  - Weekly availability constraints.
  - Fixed-block conflict avoidance.
  - Missing-availability fallback.
  - Planner and deadline-first baseline metrics.

The current planner tests cover selected behaviors. The scenario dataset is not the same as a completed aggregate evaluation across every scenario.

### Room-status tests

The room-status test suite covers the classification of live, stale, unknown, and unavailable room information.

### Running tests

From the project root:

~~~bash
flutter test
~~~

Run static analysis:

~~~bash
flutter analyze
~~~

Run the application:

~~~bash
flutter run
~~~

---

## Getting Started

### Prerequisites

Install:

- Flutter SDK (stable channel).
- Dart SDK compatible with the Flutter installation.
- Android Studio or Visual Studio Code.
- Android emulator or physical Android device.
- Node.js 22 for Cloud Functions.
- Firebase CLI.
- FlutterFire CLI.

### 1. Clone the repository

~~~bash
git clone https://github.com/sniggy2610-05/MADfinalproject.git
cd MADfinalproject
~~~

### 2. Install Flutter dependencies

~~~bash
flutter pub get
~~~

### 3. Configure Firebase

The project uses Firebase initialization through **lib/firebase_options.dart**.

For a new Firebase project, install and authenticate the Firebase tools:

~~~bash
npm install -g firebase-tools
firebase login

dart pub global activate flutterfire_cli
flutterfire configure
~~~

Select the Firebase project and platforms used by your development environment.

Enable the required Firebase services in the Firebase Console. Authentication providers, Storage, Firestore, Messaging, Remote Config, Analytics, and Crashlytics each require their relevant configuration.

### 4. Deploy Firebase rules and functions

After selecting and reviewing the intended Firebase project:

~~~bash
firebase use --add
firebase deploy --only firestore,storage,functions
~~~

Cloud Functions deployment may require an eligible billing plan and appropriate project permissions.

### 5. Configure Remote Config and platform services

Create and publish the Remote Config parameters used by the application. Configure platform-specific messaging and Crashlytics requirements before testing those services on a device.

### 6. Run the application

~~~bash
flutter run
~~~

---

## Project Structure

The following is a high-level map of the main project components. Individual files may change as development continues.

~~~
MADfinalproject/
│
├── docs/
│   └── study-planner.md
│
├── functions/
│   ├── index.js
│   └── package.json
│
├── lib/
│   ├── main.dart
│   ├── firebase_options.dart
│   └── src/
│       ├── ai_helper.dart
│       ├── firebase_services.dart
│       ├── focus_timer_page.dart
│       ├── room_status.dart
│       ├── rooms_page.dart
│       ├── study_planner.dart
│       └── theme/
│
├── test/
│   ├── ai_eval_test.dart
│   ├── focus_advice_test.dart
│   ├── room_status_test.dart
│   ├── study_planner_test.dart
│   └── data/
│       └── study_planner_cases.json
│
├── firestore.rules
├── firestore.indexes.json
├── storage.rules
├── firebase.json
├── pubspec.yaml
└── README.md
~~~

---

## Current Limitations and Future Work

The project establishes a foundation for a broader student productivity platform. The following items remain future work or require additional integration and verification:

- Integrate the study-sequence planner into a complete Study Plan screen.
- Connect planner inputs and generated schedules to authenticated user data.
- Run and report aggregate results across all 30 synthetic planner scenarios.
- Implement course groups and group membership management.
- Add collaborative group scheduling.
- Implement a synchronized multi-user focus timer.
- Add conflict detection and reconnect handling for collaborative sessions.
- Expand room discovery with additional campus locations and verified occupancy data.
- Complete end-to-end device testing for notifications and Firebase services.
- Conduct broader usability, accessibility, and offline/restart testing.

The existing individual timer is not a shared timer. The current room occupancy feature uses reported values rather than physical occupancy sensors. The study planner engine is not yet a complete end-user scheduling workflow.

### Course requirement note

The original project proposal and the Firebase implementation checklist should be checked against the instructor's final approved requirements. If the course requires SQLite or SharedPreferences as the authoritative local storage mechanism and prohibits cloud-based app storage, the current Firestore-based task/session architecture may need to be reconciled with that requirement before final submission.

---

## Team Contributions

FlowState combines Flutter application development, Firebase integration, and intelligent planning components.

### Snigdha Addagarla — Application Development and Intelligent Planning

Areas of contribution include:

- Flutter application development and interface integration.
- Task-management workflows.
- Focus-session workflows and persistent individual countdown timer.
- Study-room discovery and occupancy reporting.
- Room-status classification.
- Seven-day study-sequence planning engine.
- Deadline-first baseline and scheduling metrics.
- Synthetic planner scenarios and automated tests.
- Explainable focus recommendation logic.
- Application integration and feature testing.

### Lakshmi Mokshagna Annam — Firebase Integration and Cloud Services

Areas of contribution include:

- Firebase Authentication integration.
- Cloud Firestore data operations.
- Firebase Storage integration for task images.
- Firebase Cloud Messaging integration.
- Cloud Functions for task and announcement notification workflows.
- Firebase Remote Config integration.
- Firebase Analytics integration.
- Firebase Crashlytics integration.
- Firestore and Storage security rules.
- Firebase configuration and integration documentation.

*The team should review this section together and adjust it to reflect the work each member personally completed and verified.*

---

## Acknowledgments

Developed as part of the Mobile Application Development course at Georgia State University.

**FlowState — Organize your work. Find your focus. Build your flow.**
