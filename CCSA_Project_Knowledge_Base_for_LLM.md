# CCSA App Knowledge Base for LLM Project Report Generation

This document is a source pack for an LLM that needs to generate a project report for this codebase. It describes what the application is, what problem it solves, how the code is organized, which modules exist, how the main workflows operate, and what data structures are used.

Use this as factual grounding. Do not treat it as a polished final report. A report generator can convert this into chapters such as introduction, objectives, system analysis, design, implementation, testing, limitations, future scope, and conclusion.

## 1. Project Identity

Project name: CCSA Academic Management Application

Flutter package name: `ccsa_app`

Institutional context: Centre for Computer Science and Applications, Dibrugarh University

Project type: Mobile academic management application

Primary users:

- Students
- Teachers
- Class representatives or admin-like users for announcements, based on Firestore fields

Purpose:

The application centralizes common academic workflows for a department: login, role-based dashboards, announcements, assignments, submissions, attendance, timetable viewing, group chat, class tests, and basic test leaderboards.

High-level summary:

The app is a Flutter and Firebase mobile application. It uses Firebase Authentication for login, Cloud Firestore for live academic data, Cloudinary for uploaded files/images, Syncfusion PDF Viewer for assignment PDFs, and an Android method channel for exam-mode restrictions during tests. The application routes users by role after authentication, giving students and teachers different dashboards and feature access.

## 2. Technology Stack

Main framework and language:

- Flutter
- Dart

Backend and cloud services:

- Firebase Core
- Firebase Authentication
- Cloud Firestore
- Firebase Cloud Functions
- Firebase Cloud Messaging through a Cloud Function for announcement notifications
- Cloudinary upload API for assignment PDFs and chat images

UI and utility packages:

- `google_nav_bar` for bottom navigation
- `file_picker` for PDF selection
- `image_picker` for chat image selection
- `http` for Cloudinary and Gemini API requests
- `syncfusion_flutter_pdfviewer` for in-app PDF viewing
- `url_launcher` for opening PDFs externally
- `path_provider` and `share_plus` for attendance CSV export
- `intl` for date formatting
- `excel` is included as a dependency but is not central in the currently inspected source

Cloud Functions runtime:

- Node.js 24
- `firebase-functions`
- `firebase-admin`

Platforms:

- Android project exists under `android/`
- iOS project exists under `ios/`
- Android has custom native code for test/exam mode

## 3. Top-Level Project Structure

Important files and folders:

- `lib/main.dart`: App initialization, Firebase setup, and role-based auth gate.
- `lib/firebase_options.dart`: Generated Firebase configuration.
- `lib/screens/`: All major UI screens and feature flows.
- `lib/services/`: Reusable service classes for Firestore, Cloudinary, Gemini, user creation, and exam mode.
- `lib/utils/test_visibility.dart`: Shared logic for deciding when a published test remains visible to students.
- `functions/index.js`: Firebase Cloud Functions for announcement notifications and server-side Gemini test generation.
- `firestore.rules`: Firestore security rules.
- `firebase.json`: Firebase project and functions configuration.
- `pubspec.yaml`: Flutter dependencies and project metadata.
- `CCSA_App_Synopsis_Report.md`: Existing synopsis-style project report.
- `CCSA_Academic_Management_Application_Project_Report.docx`: Existing generated report document.
- `tools/build_project_report.py`: Script that generates a detailed Word project report.
- `test/widget_test.dart`: Default Flutter counter smoke test, not aligned with this app's actual UI.

Generated or dependency folders that should not be treated as hand-written app logic:

- `build/`
- `.dart_tool/`
- `functions/node_modules/`

## 4. Application Startup and Routing

Entry point:

- `main()` in `lib/main.dart`
- Calls `WidgetsFlutterBinding.ensureInitialized()`
- Initializes Firebase using `DefaultFirebaseOptions.currentPlatform`
- Runs `MyApp`

Root widget:

- `MyApp` returns a `MaterialApp`
- `debugShowCheckedModeBanner` is disabled
- Home screen is `AuthGate`

Authentication gate:

- `AuthGate` listens to `FirebaseAuth.instance.idTokenChanges()`
- If no Firebase user is signed in, it shows `AuthScreen`
- If a user is signed in, it reads `users/{uid}` from Firestore
- It expects a `role` field on the user document
- If `role == "student"`, it opens `StudentHome`
- If `role == "teacher"`, it opens `TeacherHome`
- If the user document is missing, it shows "User data not found"
- If the role is unsupported, it shows "Invalid user role"

Student password-change behavior:

- `AuthGate` reads `mustChangePassword` from the user document
- `StudentHome(forcePasswordChange: mustChange)` receives this flag
- `StudentHome` displays a blocking "Set New Password" dialog when required
- Password is changed through Firebase Auth `updatePassword`
- Firestore field `mustChangePassword` is then set to `false`

## 5. Authentication Module

Main file:

- `lib/screens/auth_screen.dart`

Behavior:

- Shows a role switch between Student and Teacher login.
- Student login expects a registration ID and converts it to an email using the pattern `{registrationId}@college.com`.
- Teacher login expects a full email address.
- Both use Firebase Authentication email/password login.
- Empty inputs show an error snackbar.
- Firebase Auth exceptions are mapped to simple user-facing messages.
- The actual post-login destination is handled by `AuthGate`, not by direct navigation inside the auth screen.

Important assumption:

- Student Firebase Auth email accounts must be provisioned with the `@college.com` convention.

## 6. User Roles and Permissions

Expected user document path:

- `users/{uid}`

Common fields observed in code:

- `role`: usually `student`, `teacher`, or sometimes `admin`
- `name`
- `semesterId`
- `department`
- `profilePic`
- `regId`
- `rollNo`
- `mustChangePassword`
- `isCR`
- `fcmToken`

Role usage:

- Student and teacher roles determine dashboard routing.
- Teachers can access teacher dashboard, assignment creation, attendance management, tests, and subject/group tools.
- Students can access assignments, attendance, tests, groups, announcements, and timetable.
- Announcements can be created by users whose role is `teacher`, role is `admin`, or `isCR == true`.

Important security note:

- The client UI restricts many actions, but current Firestore rules allow any signed-in user to read and write every document. This is a known limitation and should be mentioned in a serious report as a future improvement.

## 7. Student Dashboard

Main file:

- `lib/screens/student_home.dart`

Main responsibilities:

- Reads the current student profile from `users/{uid}`
- Shows greeting, semester, department, profile image, and logout button
- Uses bottom navigation for Home, Groups, Assignments, and Announcements
- Shows summary cards for:
  - Active assignments
  - Attendance percentage
  - Notices/announcements
  - Visible tests
- Shows today's schedule from `timetables/{semesterId}/slots`
- Shows weekly timetable entry point
- Shows upcoming or published tests
- Shows latest announcements

Data sources:

- `users/{uid}`
- `assignments` filtered by `semesterId`
- `attendance/{semesterId}/{date}/{subject_slot}/records/{regId}` via `collectionGroup("records")`
- `announcements`
- `tests` filtered by `semesterId`
- `timetables/{semesterId}/slots`

Test visibility:

- Uses `shouldShowTestToStudent()` from `lib/utils/test_visibility.dart`
- Only `status == "published"` tests are visible
- If a test has `scheduledAt`, it remains visible for 3 days after the scheduled date/time

## 8. Teacher Dashboard

Main file:

- `lib/screens/teacher_home.dart`

Main responsibilities:

- Reads teacher profile from `users/{uid}`
- Shows teacher greeting and profile image
- Uses `google_nav_bar` bottom navigation with:
  - Dashboard
  - Groups
  - Attendance
  - Assignments
- Provides quick actions:
  - Assignments
  - Tests
  - Announcements
  - Groups
  - Check Schedule
- Shows current class by reading `timetable/{teacherUid}/{today}` and checking current time against start/end times
- Allows teacher to start attendance for the ongoing class
- Shows subjects assigned to the teacher using `subjects.where("teacherIds", arrayContains: uid)`

Important note:

- Student timetable uses the collection `timetables`.
- Teacher dashboard current-class lookup uses `timetable` singular with teacher ID and day subcollections.
- Teacher timetable screen uses `collectionGroup("slots")` under `timetables`.
- This means there are at least two timetable data shapes in the code. A report should describe both as implemented and avoid pretending the schema is perfectly unified.

## 9. Announcement Module

Main files:

- `lib/screens/announcement_list_screen.dart`
- `lib/screens/add_announcement_screen.dart`
- `lib/screens/announcement_detail_screen.dart` exists but currently only contains an empty `AnnouncementDetailScreen` class.
- `functions/index.js` includes an announcement notification trigger.

Main Firestore collection:

- `announcements`

Fields stored when adding an announcement:

- `title`
- `content`
- `senderId`
- `senderName`
- `senderRole`
- `timestamp`

Behavior:

- Announcement list orders by `timestamp` descending.
- Users with posting rights see a floating action button to add announcements.
- Posting rights are determined by:
  - `role == "teacher"`
  - `role == "admin"`
  - `isCR == true`
- A sender can edit or delete their own announcement.
- The card logic also tries to allow admin modification, but the admin check uses the announcement sender role rather than the current user's role, so this should be treated carefully.

Cloud Function:

- `sendAnnouncementNotification` runs when a new `announcements/{id}` document is created.
- It reads all users, gathers `fcmToken` values, and sends a multicast notification with the announcement title and content.
- This assumes user documents may store FCM tokens.

## 10. Assignment Module

Main files:

- `lib/screens/create_assignment_screen.dart`
- `lib/screens/teacher_assignment_screen.dart`
- `lib/screens/student_assignments_screen.dart`
- `lib/screens/assignment_detail_screen.dart`
- `lib/screens/pdf_viewer_screen.dart`

Main Firestore collection:

- `assignments`

Assignment document fields:

- `title`
- `description`
- `groupId`
- `groupName`
- `semesterId`
- `teacherId`
- `deadline`
- `fileUrl`
- `createdAt`

Nested submission path:

- `assignments/{assignmentId}/submissions/{studentUid}`

Submission fields:

- `studentId`
- `fileUrl`
- `publicId` when replacement uploads use Cloudinary public ID
- `submittedAt`

Teacher flow:

1. Teacher opens assignment screen.
2. Existing assignments are filtered by `teacherId`.
3. Teacher taps create.
4. Teacher enters title and optional instructions.
5. Teacher selects a group from `groups` where `teacherIds` contains current teacher UID.
6. The selected group provides `semesterId`.
7. Teacher sets a deadline.
8. Teacher optionally attaches a PDF.
9. PDF is uploaded to Cloudinary raw upload endpoint.
10. Assignment document is created in Firestore.

Student flow:

1. Student opens assignments for their `semesterId`.
2. Assignments are loaded from `assignments.where("semesterId", isEqualTo: semesterId)`.
3. Assignments are sorted locally by deadline.
4. Submissions are detected using `collectionGroup("submissions").where("studentId", isEqualTo: uid)`.
5. Assignments are grouped by group ID, then group names are fetched in chunks with `whereIn`.
6. Student opens detail screen.
7. If before deadline, student can upload a PDF.
8. File is uploaded to Cloudinary and a submission document is written.
9. Student can replace a submission before deadline.

PDF viewing:

- `PdfViewerScreen` uses Syncfusion `SfPdfViewer.network`.
- The download button opens the PDF URL through `url_launcher` in an external app.

Important implementation notes:

- Cloudinary upload details are used directly from the client.
- Assignment replacement attempts to delete an old Cloudinary resource using an unsigned destroy-like request, which may not work reliably depending on Cloudinary security settings.
- `StudentAssignmentsScreen` intentionally avoids Firestore `orderBy` and sorts locally, likely to avoid index requirements.

## 11. Group and Chat Module

Main files:

- `lib/screens/groups_screen.dart`
- `lib/screens/teacher_groups_screen.dart`
- `lib/screens/chat_screen.dart`

Main Firestore collection:

- `groups`

Group fields observed:

- `subjectName`
- `semesterId`
- `teacherIds`
- `teacherNames`

Nested message path:

- `groups/{groupId}/messages/{messageId}`

Message fields:

- `type`: `text` or `image`
- `text`
- `imageUrl`
- `senderId`
- `senderName`
- `profilePic`
- `timestamp`

Group list behavior:

- Students see groups where `semesterId` equals their user `semesterId`.
- Teachers see groups where `teacherIds` contains their UID.
- Selecting a group opens `ChatScreen(groupId: group.id)`.

Chat behavior:

- Messages are read in timestamp order.
- Text messages are written directly to Firestore.
- Image messages are selected from gallery with `image_picker`, uploaded to Cloudinary, and then written to Firestore.
- UI aligns current user's messages to the right and other users' messages to the left.
- Other users' messages show profile picture and sender name.
- Image messages can be opened full screen.

## 12. Timetable Module

Main files:

- `lib/screens/student_timetable_screen.dart`
- `lib/screens/teacher_timetable_screen.dart`
- Timetable summaries also appear in `StudentHome` and `TeacherHome`

Student timetable path:

- `timetables/{semesterId}/slots/{slotId}`

Student timetable slot fields observed:

- `day`: integer weekday, where Monday is 1
- `subjectId`
- `subjectName`
- `teacherId`
- `teacherName`
- `type`
- `startHour`
- `startMinute`
- `endHour`
- `endMinute`

Student timetable behavior:

- Loads all slots under a semester.
- Groups slots by weekday.
- Sorts slots by start time.
- Displays Monday through Friday.
- Empty slots are detected when `subjectId == null`.

Teacher timetable behavior:

- Uses `collectionGroup("slots").where("teacherId", isEqualTo: teacherId)`.
- Extracts semester ID from the parent timetable document.
- Sorts by day and time.
- Highlights current class based on current time.

Teacher dashboard current-class behavior:

- Uses `timetable/{teacherUid}/{day}` where day is `mon`, `tue`, `wed`, `thu`, `fri`, `sat`, or `sun`.
- Checks documents for start/end hour/minute and opens attendance with semester, subject, and slot prefilled.

## 13. Attendance Module

Main files:

- `lib/screens/teacher_attendance_hub.dart`
- `lib/screens/teacher_attendence_screen.dart`
- `lib/screens/teacher_attendance_view_screen.dart`
- `lib/screens/teacher_subject_attendance.dart`
- `lib/screens/student_attendance_screen.dart`
- `lib/screens/teacher_subjects_screen.dart`

Note about file name:

- The attendance taking screen is named `teacher_attendence_screen.dart` with "attendence" misspelled in the file name. Imports use that spelling.

Main attendance path:

- `attendance/{semesterId}/{date}/{subjectId_slotNumber}/records/{regId}`

Attendance record fields:

- `status`: `present` or `absent`
- `timestamp`

Teacher attendance hub:

- Offers three actions:
  - Take Attendance
  - View Attendance
  - Subject Attendance

Taking attendance:

- Teacher selects semester from assigned subjects.
- Teacher selects subject from subjects filtered by semester and teacher ID.
- Student list is loaded from `users` where `role == "student"` and `semesterId` matches.
- Students are sorted by `rollNo`.
- Everyone starts as present by default.
- Teacher can enter absentee roll numbers or tap grid cells.
- Save writes one record per student under the attendance path.

Viewing attendance:

- Teacher selects semester, subject, and date mode.
- Date modes:
  - Today
  - This Month
  - Manual Range
- Data is loaded from `collectionGroup("records")`.
- Records are filtered by path parts for semester, date, and subject ID.
- Results show per-student status or counts.
- Export creates a CSV file in a temporary directory and shares it using `share_plus`.

Subject attendance:

- Loads all subjects assigned to the teacher.
- Loads students for each subject's semester.
- Reads all attendance records up to today.
- Aggregates attended and total classes per student per subject.
- Displays expandable subject cards.

Student attendance:

- Reads current user document to get `regId` and `semesterId`.
- Loads subjects for the semester.
- Reads attendance records with `collectionGroup("records")`.
- Filters records by path prefix and document ID matching the student's `regId`.
- Shows overall percentage and subject-wise present/total counts.

Important performance note:

- Several attendance screens read all `collectionGroup("records")` documents and then filter client-side. This is simple but may not scale well for large institutions.

## 14. Test and Exam Module

Main files:

- `lib/screens/create_test_screen.dart`
- `lib/screens/teacher_tests_screen.dart`
- `lib/screens/test_detail_screen.dart`
- `lib/screens/student_tests_screen.dart`
- `lib/screens/student_test_attempt_screen.dart`
- `lib/screens/teacher_test_submissions_screen.dart`
- `lib/screens/teacher_submission_review_screen.dart`
- `lib/screens/student_test_leaderboard_screen.dart`
- `lib/services/gemini_service.dart`
- `lib/services/exam_lock_service.dart`
- `lib/utils/test_visibility.dart`
- `android/app/src/main/kotlin/com/dev/zer01/ccsa_app/MainActivity.kt`

Main Firestore collection:

- `tests`

Test document fields:

- `title`
- `topic`
- `instructions`
- `format`: currently `mcq`
- `subjectId`
- `subjectName`
- `semesterId`
- `teacherId`
- `type`: currently `class`
- `status`: `draft` or `published`
- `durationMinutes`
- `marksPerQuestion`
- `questionCount`
- `totalMarks`
- `scheduledAt`
- `createdAt`
- `publishedAt`
- `questions`

Question object fields:

- `question`
- `options`: list of 4 answer options
- `correctOption`: zero-based index
- `correctAnswer`
- `explanation`
- `marks`

Nested submission path:

- `tests/{testId}/submissions/{studentUid}`

Test submission fields:

- `studentId`
- `answers`: list of selected option indexes, or `-1` for unanswered during auto submit
- `score`
- `correctCount`
- `questionCount`
- `totalMarks`
- `submittedAt`
- `attemptStarted`
- `autoSubmitted`
- `submissionReason`
- `violations`

Teacher test creation:

- Teacher selects one of their assigned subjects from `subjects.where("teacherIds", arrayContains: teacherId)`.
- Teacher sets title, topic/unit, instructions, visibility status, date/time, question count, marks per question, and duration.
- Teacher can add MCQs manually.
- Teacher can generate MCQs using `GeminiService`, which calls Gemini directly from the Flutter client using `--dart-define=GEMINI_API_KEY=...`.
- Only valid MCQs with exactly 4 options and a valid correct option are accepted.
- Saved tests are written to the `tests` collection.

Gemini support:

- Client-side `GeminiService` uses model `gemini-2.5-flash`.
- It requires `GEMINI_API_KEY` via Dart environment define.
- It asks Gemini to return JSON with MCQ questions.
- `functions/index.js` also includes a callable `generateTestQuestions` Cloud Function that checks teacher role and calls Gemini server-side. This server-side function currently asks for a different non-MCQ answer-key style schema. In the inspected Flutter code, `CreateTestScreen` uses the client-side `GeminiService`, not the callable function.

Teacher test management:

- `TeacherTestsScreen` lists tests filtered by `teacherId`.
- Tests are sorted by `createdAt` locally and grouped by subject.
- Teachers can open `TestDetailScreen`.
- Teachers can publish a draft or move a published test back to draft.
- Teachers can view submissions and review individual student answers.

Student test flow:

- `StudentTestsScreen` lists tests for the student's semester.
- Only tests passing `shouldShowTestToStudent` are shown.
- A test can be upcoming, ongoing, completed, or unavailable based on schedule and duration.
- Student opens `StudentTestAttemptScreen`.
- If already submitted, student sees score and reviewed answers.
- If not started yet, the screen says the test is not open.
- If closed, student cannot submit.
- If older than the visibility window, it is hidden or marked unavailable.
- Student begins test from a pre-test overview.
- During a test, back navigation is blocked.
- Timer counts down and auto-submits when time expires.
- Manual submission requires every question answered.

Anti-cheat/exam mode:

- `ExamLockService` calls a platform method channel named `ccsa_app/exam_mode`.
- Android `MainActivity.kt` handles:
  - `enableExamMode`
  - `disableExamMode`
  - `isInMultiWindowMode`
- On Android, exam mode:
  - Adds `FLAG_SECURE`
  - Enters immersive mode
  - Can detect multi-window mode on Android N and above
- `StudentTestAttemptScreen` observes app lifecycle changes.
- If the app becomes inactive, paused, or detached during a test, it auto-submits.
- If split-screen or multi-window is detected, it auto-submits.

Leaderboard:

- `StudentTestLeaderboardScreen` loads published tests for a semester.
- It reads submissions under each test.
- It aggregates total score, total marks, and attempted test count per student.
- It sorts by percentage, then total score, then attempted count.

## 15. Services and Utilities

`lib/services/firestore_service.dart`:

- A small helper with methods for user data, pending assignments, attendance percentage, and notices.
- Uses current Firebase Auth user ID.
- Some collection names here differ from main app usage, such as `notices` rather than `announcements`, so treat it as older or lightly used helper code.

`lib/services/user_service.dart`:

- Defines `createUserIfNotExists`.
- Creates a basic user document with placeholder fields if one does not exist.
- Not clearly called from the inspected main flow.

`lib/services/cloudinary_service.dart`:

- Provides `CloudinaryService.uploadImage(File imageFile)`.
- Uploads images to Cloudinary with the `ccsa_app` preset.
- Chat and assignments also contain their own Cloudinary upload logic inline.

`lib/services/gemini_service.dart`:

- Client-side Gemini API integration for generating MCQ tests.
- Requires API key through `String.fromEnvironment('GEMINI_API_KEY')`.
- Validates generated questions before returning them.

`lib/services/exam_lock_service.dart`:

- Wraps Android method channel calls for exam mode.
- Catches errors and fails silently to avoid crashing.

`lib/utils/test_visibility.dart`:

- Defines a 3-day visibility window after a scheduled test.
- Provides helpers for extracting `scheduledAt` and deciding student visibility.

## 16. Firebase Cloud Functions

Main file:

- `functions/index.js`

Function 1: `sendAnnouncementNotification`

- Trigger: Firestore create on `announcements/{id}`
- Reads all users
- Collects `fcmToken`
- Sends notification with title and content
- Adds `announcementId` as data payload

Function 2: `generateTestQuestions`

- Trigger: HTTPS callable
- Requires authenticated user
- Checks that authenticated user has `role == "teacher"`
- Reads subject, semester, topic, test type, instructions, question count, and marks
- Uses Gemini API key from environment variables, Firebase functions config, or local secrets
- Calls Gemini REST API
- Returns generated test title, instructions, and questions

Important note:

- This callable function exists, but the current Flutter test creation screen uses the client-side `GeminiService` instead.

## 17. Firestore Security Rules

File:

- `firestore.rules`

Current rule behavior:

- Defines `isSignedIn()` as `request.auth != null`
- Allows read and write to every document if signed in

Implications:

- This prevents public unauthenticated access.
- It does not enforce role-based permissions at the database layer.
- A production-ready system should add rules for:
  - Students can read only their own user profile and relevant academic data
  - Students can write only their own submissions and possibly chat messages
  - Teachers can write only assigned subjects, assignments, attendance, tests, and announcements
  - Announcement posting should be enforced server-side or by rules
  - Attendance writes should be limited to assigned teachers
  - Admin functions should be separated clearly

## 18. Primary Firestore Data Model

The following is the practical schema inferred from the code.

### `users/{uid}`

Likely fields:

- `role`
- `name`
- `semesterId`
- `department`
- `profilePic`
- `regId`
- `rollNo`
- `mustChangePassword`
- `isCR`
- `fcmToken`
- `createdAt`

Used by:

- Auth routing
- Student dashboard
- Teacher dashboard
- Attendance student lists
- Assignment submissions
- Test leaderboards and submission review
- Announcement sender metadata
- Chat sender metadata

### `subjects/{subjectId}`

Likely fields:

- `name`
- `semesterId`
- `teacherIds`
- `teacherNames`

Used by:

- Teacher subjects
- Teacher dashboard
- Attendance selection
- Student attendance subject labels
- Test subject selection

### `groups/{groupId}`

Likely fields:

- `subjectName`
- `semesterId`
- `teacherIds`
- `teacherNames`

Subcollections:

- `messages`

Used by:

- Group list
- Assignment target selection
- Chat

### `groups/{groupId}/messages/{messageId}`

Fields:

- `type`
- `text`
- `imageUrl`
- `senderId`
- `senderName`
- `profilePic`
- `timestamp`

### `announcements/{announcementId}`

Fields:

- `title`
- `content`
- `senderId`
- `senderName`
- `senderRole`
- `timestamp`

### `assignments/{assignmentId}`

Fields:

- `title`
- `description`
- `groupId`
- `groupName`
- `semesterId`
- `teacherId`
- `deadline`
- `fileUrl`
- `createdAt`

Subcollections:

- `submissions`

### `assignments/{assignmentId}/submissions/{studentUid}`

Fields:

- `studentId`
- `fileUrl`
- `publicId`
- `submittedAt`

### `attendance/{semesterId}/{date}/{subjectId_slot}/records/{regId}`

Fields:

- `status`
- `timestamp`

Notes:

- `date` format is `yyyy-MM-dd`
- `subjectId_slot` is built as `${selectedSubject}_${selectedSlot}`
- Document ID is student registration ID, not Firebase UID

### `timetables/{semesterId}/slots/{slotId}`

Fields:

- `day`
- `subjectId`
- `subjectName`
- `teacherId`
- `teacherName`
- `type`
- `startHour`
- `startMinute`
- `endHour`
- `endMinute`

### `timetable/{teacherUid}/{day}/{slotId}`

Fields inferred from teacher dashboard:

- `subjectId`
- `semesterId`
- `startHour`
- `startMinute`
- `endHour`
- `endMinute`

Note:

- This singular `timetable` path is used by the teacher dashboard current-class card.

### `tests/{testId}`

Fields:

- `title`
- `topic`
- `instructions`
- `format`
- `subjectId`
- `subjectName`
- `semesterId`
- `teacherId`
- `type`
- `status`
- `durationMinutes`
- `marksPerQuestion`
- `questionCount`
- `totalMarks`
- `scheduledAt`
- `createdAt`
- `publishedAt`
- `questions`

Subcollections:

- `submissions`

### `tests/{testId}/submissions/{studentUid}`

Fields:

- `studentId`
- `answers`
- `score`
- `correctCount`
- `questionCount`
- `totalMarks`
- `submittedAt`
- `attemptStarted`
- `autoSubmitted`
- `submissionReason`
- `violations`

## 19. Major User Flows

Student login flow:

1. Student selects Student on login screen.
2. Enters registration ID and password.
3. App converts registration ID to `{id}@college.com`.
4. Firebase Authentication signs in.
5. `AuthGate` reads `users/{uid}`.
6. If `role == "student"`, app opens `StudentHome`.
7. If `mustChangePassword` is true, student must set a new password.

Teacher login flow:

1. Teacher selects Teacher.
2. Enters email and password.
3. Firebase Authentication signs in.
4. `AuthGate` reads `users/{uid}`.
5. If `role == "teacher"`, app opens `TeacherHome`.

Announcement flow:

1. Authorized user opens announcements.
2. Add button appears only if teacher, admin, or class representative.
3. User enters title and content.
4. Firestore announcement document is created.
5. Announcement list updates in real time.
6. Cloud Function may send FCM notifications to users with tokens.

Assignment flow:

1. Teacher creates assignment for a group.
2. Optional PDF is uploaded to Cloudinary.
3. Assignment document stores metadata and file URL.
4. Student sees assignments for their semester.
5. Student opens detail, views PDF, and submits PDF before deadline.
6. Teacher views submission count and can open submitted PDFs.

Attendance flow:

1. Teacher chooses semester and subject.
2. App loads students for that semester.
3. Teacher marks absentees or toggles individual students.
4. App writes one record per student.
5. Student sees overall and subject-wise attendance.
6. Teacher can view date/range attendance and export CSV.

Chat flow:

1. Student or teacher opens group list.
2. App filters groups by semester or teacher assignment.
3. User opens group chat.
4. Text messages are written to Firestore.
5. Image messages are uploaded to Cloudinary, then written to Firestore.
6. Messages update through Firestore stream.

Test flow:

1. Teacher creates MCQ test.
2. Teacher may generate MCQs with Gemini, then review and edit.
3. Test is saved as draft or published.
4. Student sees published tests for their semester within visibility window.
5. Student begins test after scheduled start.
6. Exam mode starts and timer runs.
7. Student submits manually, or app auto-submits due to timeout or anti-cheat trigger.
8. Score is calculated client-side and stored in submission.
9. Teacher reviews submissions.
10. Students can view leaderboard aggregated across published tests.

## 20. Existing Documentation and Report Generation

Existing synopsis:

- `CCSA_App_Synopsis_Report.md`
- Contains introduction, problem statement, objectives, scope, tools, modules, methodology, feasibility, applications, limitations, and conclusion.

Existing generated report:

- `CCSA_Academic_Management_Application_Project_Report.docx`

Report generator script:

- `tools/build_project_report.py`
- Uses `python-docx`
- Builds a multi-chapter Word document with front matter, certificates, declaration, acknowledgement, abstract, contents, chapters, and bibliography.
- It can attempt to render using LibreOffice if available.

An LLM generating a report should use this knowledge base plus the existing synopsis/report script as context. Avoid inventing features not present in code.

## 21. Known Limitations and Risks

Security limitations:

- Firestore rules only require sign-in and do not enforce fine-grained roles.
- Some permissions are enforced only in UI code.
- Cloudinary upload preset is used from the client.
- Gemini client integration requires exposing an API key through app runtime configuration unless moved fully server-side.

Scalability limitations:

- Attendance aggregation often reads all records via `collectionGroup("records")` and filters client-side.
- Leaderboard loads tests and then submissions sequentially, which may become slow with many tests.
- Some screens perform nested Firestore reads per list item.

Schema consistency limitations:

- Both `timetables` and `timetable` collection names appear.
- Older helper service uses `notices` while main app uses `announcements`.
- Some upload handling is duplicated instead of centralized in `CloudinaryService`.

Testing limitations:

- `test/widget_test.dart` is the default Flutter counter test and does not match the actual app.
- Meaningful tests should be added for authentication gate behavior, test visibility logic, assignment deadline logic, and attendance aggregation.

Platform limitations:

- Exam mode restrictions are implemented for Android through native Kotlin.
- iOS-specific exam-mode behavior is not implemented in the inspected source.
- Internet connectivity is required for most app operations.

Feature limitations:

- No complete admin panel is visible in the inspected source.
- No offline sync workflow is implemented.
- Push notification token registration is not shown in the inspected Flutter source, although Cloud Function notification sending exists.
- Announcement detail screen is currently a placeholder.

## 22. Strengths to Highlight in a Report

- Role-based student and teacher workflows.
- Real-time Firestore streams for live academic data.
- Centralized academic features in one mobile app.
- Practical use of cloud services for authentication, database, notifications, and uploads.
- Assignment submission workflow with PDF viewing.
- Attendance taking, viewing, subject aggregation, and CSV export.
- Group-based chat with text and image messages.
- MCQ test creation, AI-assisted question generation, timed attempts, anti-cheat behavior, and leaderboards.
- Modular code organization with separate screens and services.
- Suitable departmental scope for a BCA minor/final project.

## 23. Suggested Report Outline

A project report generated from this source can use the following structure:

1. Title page and certificates
2. Abstract
3. Introduction
4. Problem statement
5. Objectives
6. Scope
7. Existing system and limitations
8. Proposed system
9. Tools and technologies
10. System architecture
11. Module descriptions
12. Database design
13. User interface and navigation
14. Implementation details
15. Testing approach
16. Advantages
17. Limitations
18. Future scope
19. Conclusion
20. Bibliography

## 24. Report-Writing Guidance for Another LLM

When writing the report:

- Present the app as a department-level academic management system, not a full university ERP.
- Mention both student and teacher dashboards.
- Use "Firebase Authentication plus Firestore role field" to explain login routing.
- Describe Firestore as the main database and Cloudinary as file/image hosting.
- Be explicit that test creation is MCQ-based.
- Do not claim fully implemented admin management unless separately verified.
- Do not claim offline support.
- Do not claim strict database-level role security; mention it as future work.
- Do not claim iOS exam lockdown; the inspected native method channel is Android-specific.
- Mention that existing testing is limited and should be expanded.
- When describing attendance, use the actual nested path structure.
- When describing assignments and tests, mention nested `submissions` subcollections.

## 25. Concise One-Paragraph Description

The CCSA Academic Management Application is a Flutter-based mobile app for the Centre for Computer Science and Applications, Dibrugarh University. It provides a role-based platform where students and teachers can log in through Firebase Authentication and access academic features backed by Cloud Firestore. Students can view announcements, assignments, timetables, groups, attendance, tests, and leaderboards, while teachers can manage assignments, announcements, attendance, groups, timetables, subjects, and MCQ-based class tests. The system uses Cloudinary for uploaded PDFs and chat images, Syncfusion PDF Viewer for document viewing, Firebase Cloud Functions for announcement notifications and server-side AI test generation support, and Android native method channels for exam-mode controls during tests.

