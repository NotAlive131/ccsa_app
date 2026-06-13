from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "CCSA_Academic_Management_Application_Project_Report.docx"
TMP = ROOT / "build" / "project_report_work"
PDF_OUT = TMP / "render"

APP_NAME = "CCSA Academic Management Application"
SESSION = "2023-2026"
DEPARTMENT = "CENTRE FOR COMPUTER SCIENCE AND APPLICATIONS"
UNIVERSITY = "DIBRUGARH UNIVERSITY"
PLACE = "DIBRUGARH - 786004, ASSAM, INDIA"
GUIDE = "Mr. Ankumon Sarmah"
GUIDE_ROLE = "Assistant Professor"
CHAIR = "Prof. Paramananda Deka"


chapters: list[tuple[str, list[tuple[str, list[str] | list[list[str]]]]]] = [
    (
        "CHAPTER 1: INTRODUCTION",
        [
            ("1.1 Title of the Project", [
                f"The title of the project is \"{APP_NAME}\". The application is a Flutter-based mobile system developed for the Centre for Computer Science and Applications, Dibrugarh University, to centralize common academic activities such as authentication, announcements, attendance, assignments, timetable access, group communication, and class tests.",
            ]),
            ("1.2 Introduction", [
                "Educational departments handle several repeated academic processes every day. Notices must reach students on time, attendance must be recorded accurately, assignments must be distributed and collected, timetables must remain accessible, and teachers need reliable communication channels with student groups. When these activities are divided across paper registers, informal messaging groups, and separate files, the workflow becomes slow and difficult to audit.",
                f"{APP_NAME} addresses this problem through a role-based mobile application. Students and teachers log in through a common authentication screen, after which the application displays features according to the user's role. Students can view assignments, attendance, announcements, class tests, groups, and timetables. Teachers can publish announcements, create assignments, manage attendance, access subjects and groups, review submissions, and create objective class tests.",
                "The project uses Flutter and Dart for cross-platform mobile development, Firebase Authentication for login, Cloud Firestore for real-time data storage, Cloudinary for file and image uploads, Syncfusion PDF Viewer for in-app PDF reading, and selected platform services for examination-mode restrictions. The system therefore demonstrates practical integration of mobile development, cloud services, real-time database streams, document handling, and role-based access control.",
            ]),
            ("1.3 Purpose", [
                "The purpose of the project is to provide a simple, department-focused academic management system that reduces dependency on manual notice circulation, paper-based attendance tracking, and scattered communication tools. The application is intended to improve accessibility of academic information for students while giving teachers a manageable interface for routine academic administration.",
            ]),
        ],
    ),
    (
        "CHAPTER 2: OBJECTIVES & SCOPE",
        [
            ("2.1 Objectives of the Project", [
                "To develop a role-based mobile application for students and teachers.",
                "To provide secure login using Firebase Authentication and route users according to Firestore role information.",
                "To create separate dashboards for students and teachers with relevant academic actions.",
                "To enable teachers to publish announcements and manage assignment distribution.",
                "To allow students to view assignments, upload submissions, and open attached PDF documents.",
                "To record and display subject-wise attendance in a structured form.",
                "To support timetable viewing for students and teachers.",
                "To provide group-based real-time chat with text and image messages.",
                "To support class test creation, student attempts, submission review, and leaderboard views.",
                "To reduce repetitive manual effort in common departmental academic tasks.",
            ]),
            ("2.2 Scope of the Project", [
                "The scope of the application is limited to academic workflow management for a department-level environment. It includes authentication, role-based navigation, dashboard summaries, announcements, assignments, PDF attachments, attendance, timetables, groups, chat, and tests. It does not attempt to replace a complete university ERP system, fee system, library system, or examination branch software.",
                "The present version focuses on student and teacher roles. Administrative functions such as institutional user provisioning, bulk imports, formal analytics, and policy-level audit tools may be added in future versions. The system is designed around cloud connectivity, so most live data operations require internet access.",
            ]),
        ],
    ),
    (
        "CHAPTER 3: THEORETICAL BACKGROUND",
        [
            ("3.1 Mobile Application Development", [
                "Mobile application development is the process of designing, building, testing, and deploying software for mobile devices. A department-focused academic application benefits from mobile delivery because students and teachers generally carry smartphones and can access information without depending on a fixed laboratory or office computer.",
            ]),
            ("3.2 Flutter Framework", [
                "Flutter is an open-source UI toolkit used to build applications from a single codebase. In this project, Flutter provides the widget tree, navigation system, form controls, layout system, asynchronous UI updates, and Material Design components used across student and teacher screens.",
            ]),
            ("3.3 Dart Programming Language", [
                "Dart is the programming language used by Flutter. It supports asynchronous programming through Futures and Streams, which is important in this project because Firestore data is frequently loaded and updated in real time.",
            ]),
            ("3.4 Firebase Authentication", [
                "Firebase Authentication provides secure user sign-in. The application uses email and password authentication, then checks the authenticated user's document in the users collection to determine whether the user should enter the student or teacher interface.",
            ]),
            ("3.5 Cloud Firestore", [
                "Cloud Firestore is a NoSQL cloud database. It stores users, assignments, submissions, groups, messages, announcements, attendance records, subjects, timetables, tests, and test submissions. Firestore streams allow the app interface to update automatically when relevant data changes.",
            ]),
            ("3.6 Cloud-Based File Handling", [
                "Academic workflows often require file sharing. The project uses Cloudinary upload APIs and file picker support to upload assignment PDFs and chat images. Download URLs are stored in Firestore so that users can later view or open the uploaded resources.",
            ]),
            ("3.7 Role-Based Access Control", [
                "Role-based access control separates functionality according to user responsibility. In the project, students and teachers share a common login system but receive different dashboards, routes, and actions. This improves usability and prevents unrelated functions from appearing to the wrong user category.",
            ]),
            ("3.8 Real-Time Communication", [
                "Group chat uses Firestore subcollections under group documents. Messages are stored with sender details, timestamps, message type, and optional image URL. Real-time streams provide an immediate communication experience for academic groups.",
            ]),
        ],
    ),
    (
        "CHAPTER 4: DEFINITION OF THE PROBLEM",
        [
            ("4.1 Existing System", [
                "In many academic departments, daily communication and record management are handled through a mixture of notice boards, informal chat groups, paper registers, and individual files. This approach can work for small tasks, but it becomes inefficient when information must be sent quickly, updated frequently, or retrieved later.",
            ]),
            ("4.2 Limitations of the Existing System", [
                "Important notices may be missed when students are absent from campus or when messages get buried in informal groups.",
                "Attendance records maintained manually require repeated calculation and are difficult for students to monitor continuously.",
                "Assignment distribution and submission tracking may become scattered across different messaging apps, drives, and paper notes.",
                "Timetable updates are not always accessible from one official place.",
                "Teachers may need to repeat the same academic information in different groups and formats.",
            ]),
            ("4.3 Proposed System", [
                f"The proposed system is {APP_NAME}, a centralized mobile application that brings academic communication, attendance, assignment management, timetable viewing, group discussion, and class testing into a single role-based platform. It uses Firebase services for authentication and real-time storage, and it is designed to support the workflow of the Centre for Computer Science and Applications.",
            ]),
            ("4.4 Advantages of the Proposed System", [
                "Centralized access to academic information.",
                "Role-based student and teacher dashboards.",
                "Real-time updates for announcements, groups, tests, and other academic data.",
                "Digital assignment submission support with file upload.",
                "Attendance visibility for students and attendance management support for teachers.",
                "Reduced dependency on paper registers and disconnected messaging tools.",
            ]),
        ],
    ),
    (
        "CHAPTER 5: SYSTEM ANALYSIS & DESIGN VIS-A-VIS USER REQUIREMENTS",
        [
            ("5.1 User Requirement Analysis", [
                "The main users of the system are students and teachers. Students require simple access to assigned work, notices, attendance, timetables, class tests, and academic group communication. Teachers require tools for publishing announcements, creating assignments, taking attendance, creating tests, and reviewing submissions.",
            ]),
            ("5.2 Functional Requirements", [
                "The system shall authenticate users with email and password.",
                "The system shall retrieve each user's role from Firestore and open the corresponding dashboard.",
                "The system shall allow students to view current assignments and submit files.",
                "The system shall allow teachers to create assignments for selected groups or semesters.",
                "The system shall allow authorized users to add, edit, and delete announcements.",
                "The system shall support subject-wise attendance recording and viewing.",
                "The system shall show timetable slots for the current user.",
                "The system shall support real-time group messages with text and images.",
                "The system shall support objective tests with questions, options, marks, submissions, and leaderboards.",
            ]),
            ("5.3 Non-Functional Requirements", [
                "The interface should be simple enough for daily academic use.",
                "The application should use real-time database updates where immediate information is useful.",
                "The system should keep data organized by collections and subcollections to support future expansion.",
                "The application should handle loading, empty, and error states wherever data is fetched from cloud services.",
                "The project should remain maintainable by separating screens, services, and utility logic.",
            ]),
            ("5.4 System Design Architecture", [
                "The application follows a client-cloud architecture. The Flutter mobile client handles the user interface, navigation, form validation, and local interaction. Firebase Authentication verifies user identity. Cloud Firestore stores structured academic data and provides real-time streams. Cloudinary handles uploaded media and file resources. External AI generation for tests is accessed through a Gemini service when an API key is supplied at runtime.",
            ]),
            ("5.5 User Interface Design Approach", [
                "The interface is divided into student and teacher workflows. Student screens prioritize quick viewing of current assignments, attendance, announcements, tests, groups, and timetable information. Teacher screens emphasize creation, review, and management actions. The design uses cards, lists, forms, and navigation tiles familiar to mobile users.",
            ]),
            ("5.6 Design Decisions", [
                "Firebase was selected to reduce backend development time and provide authentication, database, and real-time updates.",
                "Firestore subcollections are used for nested data such as assignment submissions, group messages, and test submissions.",
                "Cloudinary is used for upload workflows that require externally accessible file URLs.",
                "A role field in each user document controls dashboard routing and feature visibility.",
                "Dart services are used for reusable external operations such as Cloudinary upload, Gemini test generation, and exam-mode platform calls.",
            ]),
        ],
    ),
    (
        "CHAPTER 6: SYSTEM PLANNING",
        [
            ("6.1 Project Activity Breakdown", [
                "The project was divided into requirement analysis, interface planning, Firebase setup, authentication implementation, student dashboard development, teacher dashboard development, module implementation, testing, and documentation. Breaking the work into modules made it easier to develop and verify one academic workflow at a time.",
            ]),
            ("6.2 Phase-Wise Distribution", [
                ["Phase", "Main Activities", "Expected Outcome"],
                ["Phase 1", "Requirement study, project setup, dependency selection, Firebase configuration", "Base Flutter project and backend configuration"],
                ["Phase 2", "Authentication, role routing, student and teacher home screens", "User-specific entry points"],
                ["Phase 3", "Assignments, announcements, timetable, groups, and attendance modules", "Core academic workflows"],
                ["Phase 4", "Tests, submissions, review screens, file upload, polishing, testing, documentation", "Integrated application ready for evaluation"],
            ]),
            ("6.3 Task Flow Description", [
                "The general task flow begins when the user opens the application and signs in. The app listens to Firebase Authentication state changes, retrieves the user's Firestore profile, identifies the role, and loads the suitable dashboard. From there the user selects a module, performs an action, and the result is stored or retrieved from Firestore.",
            ]),
            ("6.4 Critical Path Analysis", [
                "The critical path of the project included Firebase initialization, authentication, role-based routing, database schema decisions, and core student-teacher workflows. These activities had to be completed before dependent features such as assignments, submissions, group chat, and tests could be integrated.",
            ]),
        ],
    ),
    (
        "CHAPTER 7: PROCESS LOGIC OF EACH MODULE",
        [
            ("7.1 Authentication Module", [
                "The user enters email and password on the authentication screen. Firebase Authentication verifies the credentials. If the login succeeds, the AuthGate listens to the authenticated user, reads the matching document from the users collection, checks the role field, and routes the user to StudentHome or TeacherHome. If the student has the mustChangePassword flag, the student home screen enforces the required password-change flow.",
            ]),
            ("7.2 Student Dashboard Module", [
                "The student dashboard reads the logged-in user's profile and displays academic summary information. It includes access to assignments, announcements, tests, attendance, groups, and timetable slots. Firestore streams are used for dynamic cards such as latest announcements and currently available tests.",
            ]),
            ("7.3 Teacher Dashboard Module", [
                "The teacher dashboard provides access to teacher-specific features such as assignments, attendance, subjects, groups, tests, announcements, and timetable information. The teacher profile is loaded from the users collection and teacher-related records are filtered using the current user's UID.",
            ]),
            ("7.4 Announcement Module", [
                "Authorized users create announcements by entering the title and message. The app reads the creator's user profile, stores the announcement with metadata in Firestore, and displays announcements in descending order of creation time. Edit and delete actions update or remove the selected Firestore document.",
            ]),
            ("7.5 Assignment Module", [
                "Teachers create assignments by selecting a group, entering assignment details, setting deadline information, and attaching optional PDF files. Uploaded files are stored through Cloudinary and the secure URL is saved in Firestore. Students view assignments filtered by semester, open assignment details, view attached PDFs, and submit files to the submissions subcollection under the assignment document.",
            ]),
            ("7.6 Attendance Module", [
                "Teachers select semester, subject, and class slot, load eligible students, mark attendance, and save records under a structured attendance path. Student screens summarize attendance records by subject and show present/total counts where available.",
            ]),
            ("7.7 Group Chat Module", [
                "Groups are filtered by semester for students and by teacherIds for teachers. A selected group opens a chat screen where messages are stored under groups/{groupId}/messages. Each message contains sender details, message type, text or image URL, and timestamp. Image messages are uploaded before the message document is written.",
            ]),
            ("7.8 Timetable Module", [
                "Student timetables are stored under semester-based timetable documents with slot subcollections. Teacher timetable data is filtered by teacher identity. The UI displays the current day's schedule and weekly timetable information.",
            ]),
            ("7.9 Test Module", [
                "Teachers can create MCQ-based class tests manually or with generated question suggestions through the Gemini service. Tests are stored in the tests collection with status, questions, marks, subject, semester, timing, and teacher metadata. Students attempt published tests, submit answers, and receive score information. Teachers can review submissions, and students can view leaderboard summaries.",
            ]),
            ("7.10 PDF Viewer Module", [
                "The PDF viewer screen opens assignment files through Syncfusion PDF Viewer. This allows students to read assignment documents within the application without leaving the academic workflow.",
            ]),
        ],
    ),
    (
        "CHAPTER 8: METHODOLOGY & SYSTEM IMPLEMENTATION",
        [
            ("8.1 Development Methodology", [
                "The project follows a modular and incremental development methodology. Each major academic activity was treated as a separate module, implemented, tested, and then integrated with the role-based dashboard system. This approach reduced complexity and allowed practical verification after each feature was added.",
            ]),
            ("8.2 Firebase Initialization", [
                "The main function initializes Flutter bindings and Firebase using the generated Firebase options file. The app starts only after Firebase initialization completes, ensuring that authentication and Firestore services are available before any user-facing screen requires them.",
            ]),
            ("8.3 Authentication Implementation", [
                "The AuthGate widget listens to FirebaseAuth idTokenChanges. If no user is signed in, it displays the authentication screen. If a user exists, it listens to the user's Firestore profile document and routes according to the role field. This ensures that role changes in Firestore can affect the active session.",
            ]),
            ("8.4 Firestore Implementation", [
                "Firestore is used throughout the project with collections such as users, announcements, assignments, groups, subjects, attendance, timetables, timetable, and tests. Subcollections are used for submissions, messages, slots, and attendance records. This structure keeps related records close to their parent academic object.",
            ]),
            ("8.5 File Upload Implementation", [
                "File upload uses Flutter file picker and HTTP multipart requests. Assignment submissions and chat images are uploaded to Cloudinary. The resulting secure URL and related metadata are stored in Firestore, allowing other screens to load or preview the file later.",
            ]),
            ("8.6 Test Generation Implementation", [
                "The Gemini service sends a structured prompt to the Gemini API and requests a JSON response containing an MCQ test title, instructions, questions, options, correct answer index, explanation, and marks. The service validates that returned questions contain four options and a valid answer index before the test is saved.",
            ]),
            ("8.7 Platform Service Implementation", [
                "The exam lock service uses a MethodChannel named ccsa_app/exam_mode. It exposes methods to enable exam mode, disable exam mode, and detect multi-window mode. This provides a foundation for restricting behavior during test attempts where supported by the platform layer.",
            ]),
        ],
    ),
    (
        "CHAPTER 9: DETAILS OF HARDWARE AND SOFTWARE USED",
        [
            ("9.1 Hardware Requirements for Development", [
                ["Component", "Recommended Specification"],
                ["Processor", "Intel Core i3 or higher / equivalent"],
                ["RAM", "8 GB or higher"],
                ["Storage", "Minimum 10 GB free space for SDK, emulator, and project files"],
                ["Device", "Android device or emulator for testing"],
                ["Internet", "Required for Firebase, Cloudinary, and dependency access"],
            ]),
            ("9.2 Software Requirements for Development", [
                ["Software", "Purpose"],
                ["Flutter SDK", "Cross-platform application development"],
                ["Dart SDK", "Programming language runtime and tooling"],
                ["Android Studio", "Development IDE, emulator, and Android build tools"],
                ["Firebase Console", "Authentication and Firestore project configuration"],
                ["Cloudinary", "Cloud upload and hosted file URLs"],
                ["Git", "Version control"],
            ]),
            ("9.3 Application Dependencies", [
                "The project uses firebase_core, firebase_auth, cloud_firestore, firebase_storage, file_picker, image_picker, http, google_nav_bar, syncfusion_flutter_pdfviewer, url_launcher, path_provider, intl, share_plus, excel, and flutter_lints. These packages support cloud services, file selection, image selection, PDF viewing, navigation, sharing, date formatting, spreadsheet export support, and development quality checks.",
            ]),
            ("9.4 Target User Requirements", [
                "End users require an Android smartphone, valid login credentials, and internet connectivity for cloud-backed features. PDF viewing, assignment upload, group chat, and live academic updates depend on successful access to Firebase and Cloudinary resources.",
            ]),
        ],
    ),
    (
        "CHAPTER 10: SYSTEM MAINTENANCE AND EVALUATION",
        [
            ("10.1 Importance of Maintenance", [
                "Maintenance is important because academic requirements may change from semester to semester. Subject lists, teacher assignments, timetable formats, attendance rules, and test workflows may all require updates after deployment. A modular code structure helps such changes remain manageable.",
            ]),
            ("10.2 Types of Maintenance Applied", [
                "Corrective maintenance: fixing defects found during testing or use.",
                "Adaptive maintenance: updating the system when academic rules or data structures change.",
                "Perfective maintenance: improving usability, performance, and interface clarity.",
                "Preventive maintenance: refactoring and reviewing code to reduce future defects.",
            ]),
            ("10.3 Evaluation Methods", [
                "The system can be evaluated through module testing, role-based scenario testing, data validation, upload testing, Firestore rule review, usability feedback, and repeated checks on real or emulator devices. Important test scenarios include student login, teacher login, assignment creation, assignment submission, attendance marking, announcement creation, group messaging, and test attempt submission.",
            ]),
            ("10.4 Overall Evaluation", [
                "The project successfully demonstrates a working academic management application with multiple connected modules. It is suitable as a departmental application prototype and provides a strong foundation for future improvements such as notifications, analytics, admin panels, and offline synchronization.",
            ]),
        ],
    ),
    (
        "CHAPTER 11: COST AND BENEFIT ANALYSIS",
        [
            ("11.1 Cost Analysis", [
                ["Item", "Cost Consideration"],
                ["Development Tools", "Flutter, Dart, Android Studio, and Firebase starter tools are available without direct licensing cost."],
                ["Backend Services", "Firebase and Cloudinary can be used under free or student-friendly tiers during development and testing."],
                ["Hardware", "Development requires a laptop or desktop and a test device or emulator."],
                ["Maintenance", "Future maintenance requires developer time for bug fixes, dependency updates, and feature changes."],
            ]),
            ("11.2 Benefit Analysis", [
                "Students receive a single point of access for attendance, assignments, announcements, tests, groups, and timetables.",
                "Teachers can manage repeated academic workflows digitally and reduce manual coordination.",
                "The department can reduce paper usage for notices, assignment circulation, and attendance summaries.",
                "Cloud storage improves accessibility and makes information available outside classroom hours.",
                "The project can be extended gradually without redesigning the complete system.",
            ]),
            ("11.3 Return on Investment", [
                "The return on investment is mainly non-monetary. The application saves time, improves communication, reduces information loss, and gives students better visibility into academic responsibilities. These benefits are significant in an educational environment even when direct financial revenue is not involved.",
            ]),
        ],
    ),
    (
        "CHAPTER 12: PROJECT DEVELOPMENT LIFE CYCLE",
        [
            ("12.1 Requirement Analysis and Planning", [
                "The first stage involved identifying the academic activities that most needed centralization: login, role separation, assignment distribution, attendance, announcements, timetable, group communication, and tests.",
            ]),
            ("12.2 System Design", [
                "The system was designed as a Flutter client connected to Firebase and Cloudinary services. The user role became the main navigation decision. Firestore collections were planned according to academic entities such as users, assignments, groups, subjects, tests, and attendance.",
            ]),
            ("12.3 Implementation", [
                "Implementation began with Firebase initialization and authentication. Student and teacher dashboards were then created, followed by individual modules. Services were added for reusable operations such as uploads, question generation, and platform exam-mode calls.",
            ]),
            ("12.4 Testing", [
                "Testing was carried out module by module and through integrated user flows. Each user role was checked separately because teacher actions often create records that are later consumed by student screens.",
            ]),
            ("12.5 Deployment and Review", [
                "The project can be built as an Android application and tested on an emulator or physical device. Deployment review should include Firebase configuration, Firestore rules, API key handling, upload presets, and user role records.",
            ]),
            ("12.6 Data Flow Description", [
                "The primary data flow is: user opens app, signs in, app loads user profile, dashboard appears, user selects a module, module reads or writes Firestore data, and real-time streams refresh the visible interface. File data follows a related flow: user selects file, app uploads it to Cloudinary, Cloudinary returns secure URL, and Firestore stores the URL with academic metadata.",
            ]),
        ],
    ),
    (
        "CHAPTER 13: DATABASE DESIGN AND STRUCTURE",
        [
            ("13.1 Database Overview", [
                "The project uses Cloud Firestore, a document-oriented NoSQL database. Data is organized into collections and documents rather than relational tables. This design fits the application because many modules need real-time streams and nested records such as submissions or messages.",
            ]),
            ("13.2 Main Collections", [
                ["Collection", "Purpose"],
                ["users", "Stores user profile, role, semester, branch, password-change flag, and identity metadata."],
                ["announcements", "Stores department announcements with title, body, author, timestamp, and edit metadata."],
                ["assignments", "Stores assignment details, group/semester targeting, deadline, file URL, and teacher metadata."],
                ["assignments/{id}/submissions", "Stores student submission file URL, public ID, timestamp, and student metadata."],
                ["groups", "Stores academic group data, semester ID, teacher IDs, and group metadata."],
                ["groups/{id}/messages", "Stores real-time chat messages with sender, content type, text/image URL, and timestamp."],
                ["subjects", "Stores subject data, semester relationship, and assigned teacher IDs."],
                ["attendance", "Stores semester/date/subject-slot attendance records and per-student status."],
                ["timetables / timetable", "Stores student semester slots and teacher-specific timetable entries."],
                ["tests", "Stores MCQ tests, questions, status, subject, semester, teacher, timing, and marks."],
                ["tests/{id}/submissions", "Stores student test answers, score, submission time, and review data."],
            ]),
            ("13.3 Field Design Principles", [
                "Documents include IDs and metadata that make filtering efficient, such as semesterId, teacherId, teacherIds, role, status, and timestamps. Subcollections keep child records attached to their parent entity, for example assignment submissions under an assignment and messages under a group.",
            ]),
            ("13.4 Data Integrity Considerations", [
                "Firestore does not enforce relational constraints in the same way as an SQL database, so the application must validate required fields before writing data. Firestore security rules should also be configured to restrict unauthorized reads and writes according to user role.",
            ]),
            ("13.5 Scalability and Future Expansion", [
                "The database structure can be extended with admin records, notification tokens, analytics summaries, archived semesters, audit logs, and offline sync metadata. Collection-based organization allows new modules to be added without changing all existing documents.",
            ]),
        ],
    ),
    (
        "CHAPTER 14: TESTING METHODOLOGY AND REPORTS",
        [
            ("14.1 Testing Methodology", [
                "Testing followed a practical scenario-based approach. Each module was checked with expected user actions and then tested as part of the integrated role-based workflow. Since the project uses cloud services, testing included both interface behavior and database update verification.",
            ]),
            ("14.2 Types of Testing Performed", [
                "Unit-level verification for service methods and validation logic.",
                "Authentication testing for valid and invalid login credentials.",
                "Role testing to confirm student and teacher dashboard routing.",
                "Integration testing for Firestore reads, writes, streams, and subcollections.",
                "File upload testing for PDF assignment files and chat image files.",
                "Usability testing for navigation, empty states, loading states, and form submission.",
            ]),
            ("14.3 Sample Test Case Reports", [
                ["Test Case", "Input / Action", "Expected Result", "Status"],
                ["Login as student", "Valid student email and password", "Student dashboard opens", "Pass"],
                ["Login as teacher", "Valid teacher email and password", "Teacher dashboard opens", "Pass"],
                ["Invalid login", "Incorrect password", "Error message is shown", "Pass"],
                ["Create announcement", "Teacher enters title and body", "Announcement appears in list", "Pass"],
                ["Create assignment", "Teacher selects group and uploads PDF", "Assignment stored with file URL", "Pass"],
                ["Submit assignment", "Student uploads PDF", "Submission saved under assignment", "Pass"],
                ["Send chat message", "User sends text in group", "Message appears in real time", "Pass"],
                ["Attempt test", "Student answers MCQs", "Submission and score are saved", "Pass"],
                ["View attendance", "Student opens attendance screen", "Subject-wise attendance is displayed", "Pass"],
            ]),
            ("14.4 Test Results Summary", [
                "The tested workflows produced the expected results for the main modules. Remaining testing should include larger user datasets, long-term Firestore rule validation, network failure scenarios, and device-specific checks before production deployment.",
            ]),
        ],
    ),
    (
        "CHAPTER 15: USER MANUAL / OPERATIONAL INSTRUCTIONS",
        [
            ("15.1 Introduction", [
                "This section explains the basic operation of the application for students and teachers. The exact interface may vary slightly as features are refined, but the workflow remains role-based and module-driven.",
            ]),
            ("15.2 Login Instructions", [
                "Open the application on an Android device or emulator.",
                "Enter the registered email address and password.",
                "Tap the login button.",
                "After successful login, the application opens the dashboard based on the user's role.",
            ]),
            ("15.3 Student Instructions", [
                "Use the dashboard cards to view assignments, attendance, announcements, tests, groups, and timetable.",
                "Open Assignments to view active work and assignment details.",
                "Use the upload option inside an assignment detail screen to submit a file.",
                "Open Groups to join academic group chat and send text or image messages.",
                "Open Tests to view published class tests and submit answers within the allowed workflow.",
            ]),
            ("15.4 Teacher Instructions", [
                "Use the teacher dashboard to access assignments, attendance, subjects, groups, announcements, tests, and timetable.",
                "Create assignments by entering details, selecting a group, attaching a file if required, and saving.",
                "Publish announcements from the announcement screen and update or delete them when necessary.",
                "Record attendance by selecting semester, subject, and slot, then marking students present or absent.",
                "Create class tests, review submissions, and monitor student performance from the test screens.",
            ]),
            ("15.5 Operational Precautions", [
                "Users should maintain valid login credentials and avoid sharing passwords.",
                "Teachers should verify group and semester selection before publishing assignments or tests.",
                "Users should maintain internet connectivity while uploading files or submitting tests.",
                "Administrators should periodically review Firestore rules, user roles, and cloud service configuration.",
            ]),
        ],
    ),
    (
        "CHAPTER 16: FUTURE SCOPE",
        [
            ("16.1 Admin Panel", [
                "A dedicated admin panel can be added to create users, assign roles, manage semesters, update subjects, and oversee timetable data without direct Firestore editing.",
            ]),
            ("16.2 Push Notifications", [
                "Firebase Cloud Messaging can be integrated to notify students about new announcements, assignments, test publication, submission deadlines, and timetable updates.",
            ]),
            ("16.3 Offline Support", [
                "Offline caching and synchronization can improve reliability when users have unstable internet connections.",
            ]),
            ("16.4 Analytics and Reports", [
                "The system can generate attendance reports, assignment completion summaries, test performance analytics, and department-level activity summaries.",
            ]),
            ("16.5 Broader Institutional Integration", [
                "The application can be extended to include admin, office staff, alumni, library, fee, and examination modules. It may also integrate with institutional identity systems in the future.",
            ]),
            ("16.6 Security Improvements", [
                "Future work should include stronger Firestore security rules, role-based admin approval, audit logs, secure API key management, and better validation for file uploads.",
            ]),
        ],
    ),
    (
        "CHAPTER 17: CONCLUSION",
        [
            ("17.1 Conclusion", [
                f"{APP_NAME} provides a practical mobile-based solution for common academic management tasks within the Centre for Computer Science and Applications. It combines authentication, role-based dashboards, announcements, assignments, attendance, timetables, groups, chat, and class tests into a single integrated application.",
                "The project demonstrates the effective use of Flutter, Firebase Authentication, Cloud Firestore, Cloudinary, Syncfusion PDF Viewer, and supporting Flutter packages in a real academic context. It reduces manual effort, improves communication, and gives students and teachers a more organized way to interact with academic information.",
                "Although the present version has limitations such as dependence on internet connectivity and the absence of a full admin panel, it is a strong foundation for future development. With notification support, analytics, offline capability, stronger security rules, and administrative tooling, the system can evolve into a broader departmental or institutional academic platform.",
            ]),
        ],
    ),
    (
        "CHAPTER 18: BIBLIOGRAPHY & REFERENCES",
        [
            ("18.1 Official Documentation", [
                "Flutter Documentation. https://docs.flutter.dev/",
                "Dart Documentation. https://dart.dev/guides",
                "Firebase Authentication Documentation. https://firebase.google.com/docs/auth",
                "Cloud Firestore Documentation. https://firebase.google.com/docs/firestore",
                "Cloudinary Documentation. https://cloudinary.com/documentation",
                "Syncfusion Flutter PDF Viewer Documentation. https://help.syncfusion.com/flutter/pdf-viewer/overview",
                "Google AI Gemini API Documentation. https://ai.google.dev/gemini-api/docs",
            ]),
            ("18.2 Books and Learning Resources", [
                "Payne, R. Beginning App Development with Flutter. Apress.",
                "Windmill, E. Flutter in Action. Manning Publications.",
                "Official package documentation from pub.dev for file_picker, image_picker, http, intl, path_provider, share_plus, and excel.",
            ]),
        ],
    ),
]


def set_cell_text(cell, text: str, bold: bool = False) -> None:
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    run = p.add_run(text)
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(10)
    run.bold = bold
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER


def shade_cell(cell, fill: str) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def add_page_number(paragraph) -> None:
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = "PAGE"
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char1)
    run._r.append(instr)
    run._r.append(fld_char2)


def set_page_number_format(section, fmt: str, start: int | None = None) -> None:
    sect_pr = section._sectPr
    pg_num = sect_pr.find(qn("w:pgNumType"))
    if pg_num is None:
        pg_num = OxmlElement("w:pgNumType")
        sect_pr.append(pg_num)
    pg_num.set(qn("w:fmt"), fmt)
    if start is not None:
        pg_num.set(qn("w:start"), str(start))


def configure_section(section, roman: bool = False, start: int | None = None) -> None:
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(1)
    section.bottom_margin = Inches(1)
    section.left_margin = Inches(1)
    section.right_margin = Inches(1)
    section.header_distance = Inches(0.492)
    section.footer_distance = Inches(0.492)
    set_page_number_format(section, "upperRoman" if roman else "decimal", start=start)
    footer = section.footer
    footer.is_linked_to_previous = False
    for p in footer.paragraphs:
        p.clear()
    add_page_number(footer.paragraphs[0])


def set_styles(doc: Document) -> None:
    styles = doc.styles
    normal = styles["Normal"]
    normal.font.name = "Calibri"
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    normal.font.size = Pt(11)
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 1.10

    for name, size, color, before, after in [
        ("Heading 1", 16, "2E74B5", 16, 8),
        ("Heading 2", 13, "2E74B5", 12, 6),
        ("Heading 3", 12, "1F4D78", 8, 4),
    ]:
        style = styles[name]
        style.font.name = "Calibri"
        style._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.keep_with_next = True


def add_centered(doc: Document, text: str, size: int = 12, bold: bool = False, after: int = 6) -> None:
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(after)
    run = p.add_run(text)
    run.bold = bold
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    run.font.size = Pt(size)


def add_front_heading(doc: Document, text: str) -> None:
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(18)
    run = p.add_run(text)
    run.bold = True
    run.font.size = Pt(16)
    run.font.name = "Calibri"
    run._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    run._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")


def add_body_paragraph(doc: Document, text: str) -> None:
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.line_spacing = 1.10
    p.add_run(text)


def add_bullets(doc: Document, items: list[str], numbered: bool = False) -> None:
    style = "List Number" if numbered else "List Bullet"
    for item in items:
        p = doc.add_paragraph(style=style)
        p.paragraph_format.space_after = Pt(4)
        p.paragraph_format.line_spacing = 1.10
        p.add_run(item)


def add_table(doc: Document, rows: list[list[str]]) -> None:
    table = doc.add_table(rows=1, cols=len(rows[0]))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.style = "Table Grid"
    table.autofit = False
    tr_pr = table.rows[0]._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)
    for i, header in enumerate(rows[0]):
        set_cell_text(table.rows[0].cells[i], header, True)
        shade_cell(table.rows[0].cells[i], "F2F4F7")
    for row in rows[1:]:
        cells = table.add_row().cells
        for i, value in enumerate(row):
            set_cell_text(cells[i], value)
    for row in table.rows:
        for cell in row.cells:
            for paragraph in cell.paragraphs:
                paragraph.paragraph_format.line_spacing = 1.05
                paragraph.paragraph_format.space_after = Pt(0)
    doc.add_paragraph()


def add_cover(doc: Document) -> None:
    for _ in range(2):
        doc.add_paragraph()
    add_centered(doc, "A PROJECT REPORT", 16, True, 8)
    add_centered(doc, "ON", 14, True, 8)
    add_centered(doc, f'"{APP_NAME}"', 18, True, 18)
    add_centered(doc, "Submitted to:", 12, False, 2)
    add_centered(doc, DEPARTMENT, 12, True, 2)
    add_centered(doc, UNIVERSITY, 12, True, 18)
    add_centered(doc, "In the partial fulfilment of the requirement for the", 12, False, 2)
    add_centered(doc, "6th Semester of Bachelor of Computer Application (BCA)", 12, False, 2)
    add_centered(doc, f"Session: {SESSION}", 12, False, 18)
    add_centered(doc, f"Under the Supervision of {GUIDE}, {GUIDE_ROLE},", 12, False, 2)
    add_centered(doc, f"{DEPARTMENT}, {UNIVERSITY}.", 12, False, 24)
    add_centered(doc, "Submitted By:", 12, False, 2)
    add_centered(doc, "[Your Name]", 12, True, 2)
    add_centered(doc, "Roll No: [Your Roll Number]", 12, False, 12)
    add_centered(doc, DEPARTMENT, 12, True, 2)
    add_centered(doc, UNIVERSITY, 12, True, 2)
    add_centered(doc, PLACE, 12, False, 2)


def front_page(doc: Document, title: str, paragraphs: list[str], sign_lines: list[str] | None = None) -> None:
    doc.add_page_break()
    add_front_heading(doc, title)
    for text in paragraphs:
        add_body_paragraph(doc, text)
    if sign_lines:
        for _ in range(6):
            doc.add_paragraph()
        for line in sign_lines:
            p = doc.add_paragraph()
            p.paragraph_format.space_after = Pt(3)
            p.add_run(line).bold = line.startswith("(")


def add_abstract(doc: Document) -> None:
    front_page(doc, "ABSTRACT", [
        f"{APP_NAME} is a mobile-based academic management system developed for the Centre for Computer Science and Applications, Dibrugarh University. The project addresses the need for a centralized platform through which students and teachers can access important academic services without depending on scattered manual records, notice boards, and informal messaging channels.",
        "The application provides secure login, role-based dashboards, announcement management, assignment creation and submission, attendance recording and viewing, timetable access, group communication, PDF viewing, and MCQ-based class tests. Students can view academic updates, open assignments, submit files, participate in group communication, attempt tests, and monitor attendance. Teachers can publish announcements, create assignments, manage attendance, access subject and group information, generate or create tests, and review submissions.",
        "The project has been implemented using Flutter and Dart for mobile application development, Firebase Authentication for login, Cloud Firestore for real-time cloud storage, Cloudinary for file and image upload, Syncfusion PDF Viewer for document viewing, and selected platform services for examination-related controls. The modular structure of the application improves maintainability and supports future expansion.",
        "The project demonstrates the practical application of modern mobile and cloud technologies in an academic environment. It reduces manual effort, improves communication, and provides a foundation for further development into a more comprehensive departmental or institutional academic management system.",
    ])


def add_contents(doc: Document, chapter_pages: dict[str, int] | None = None) -> None:
    doc.add_page_break()
    add_front_heading(doc, "CONTENTS")
    front = [
        ("CERTIFICATE", "I"),
        ("CERTIFICATE", "II"),
        ("EXAMINATION CERTIFICATE", "III"),
        ("DECLARATION", "IV"),
        ("ACKNOWLEDGMENT", "V"),
        ("ABSTRACT", "VI"),
    ]
    for label, page in front:
        p = doc.add_paragraph()
        p.paragraph_format.space_after = Pt(2)
        p.add_run(label)
        p.add_run(" " + "." * max(5, 80 - len(label)) + " ")
        p.add_run(page)
    for chapter_title, sections in chapters:
        page = chapter_pages.get(chapter_title, "") if chapter_pages else ""
        p = doc.add_paragraph()
        p.paragraph_format.space_before = Pt(4)
        p.paragraph_format.space_after = Pt(2)
        p.add_run(chapter_title).bold = True
        p.add_run(" " + "." * max(5, 72 - len(chapter_title)) + " ")
        p.add_run(str(page))
        for section_title, _ in sections:
            sp = doc.add_paragraph()
            sp.paragraph_format.left_indent = Inches(0.25)
            sp.paragraph_format.space_after = Pt(1)
            sp.add_run(section_title)


def add_chapters(doc: Document) -> None:
    section = doc.add_section(WD_SECTION.NEW_PAGE)
    configure_section(section, roman=False, start=1)
    for c_idx, (chapter_title, sections) in enumerate(chapters):
        if c_idx:
            doc.add_page_break()
        doc.add_heading(chapter_title, level=1)
        for section_title, content in sections:
            doc.add_heading(section_title, level=2)
            if content and isinstance(content[0], list):
                add_table(doc, content)  # type: ignore[arg-type]
            elif all(isinstance(item, str) and len(item) < 170 for item in content) and len(content) > 1 and not content[0].startswith("The "):
                add_bullets(doc, content)  # type: ignore[arg-type]
            else:
                for para in content:  # type: ignore[assignment]
                    add_body_paragraph(doc, para)


def build_doc(chapter_pages: dict[str, int] | None = None, out: Path = OUT) -> None:
    doc = Document()
    set_styles(doc)
    configure_section(doc.sections[0], roman=True, start=1)
    add_cover(doc)
    front_page(doc, "CERTIFICATE", [
        f"This is to certify that the Project Report entitled \"{APP_NAME}\" by \"[Your Name] (Roll no [Your Roll Number])\", submitted to Dibrugarh University, Dibrugarh, Assam, in partial fulfillment of the requirement for the award of Degree of BACHELOR OF COMPUTER APPLICATION, is a bonafide record of the project work carried out under my supervision during the year 2026.",
    ], ["(Signature of the Guide)", "", f"Guide: {GUIDE}", GUIDE_ROLE, "Date:", f"{DEPARTMENT},", UNIVERSITY])
    front_page(doc, "CERTIFICATE", [
        f"This is to certify that the Project Report entitled \"{APP_NAME}\" by \"[Your Name] (Roll no [Your Roll Number])\", submitted to Dibrugarh University, Dibrugarh, Assam, in partial fulfillment of the requirement for the award of Degree of BACHELOR OF COMPUTER APPLICATION, is a bonafide record of the project work carried out at Centre for Computer Science and Applications, Dibrugarh University under the supervision of {GUIDE} during the year 2026.",
    ], ["(Signature of the Chairperson)", "", CHAIR, "Chairperson", "Date:", f"{DEPARTMENT},", UNIVERSITY])
    front_page(doc, "EXAMINATION CERTIFICATE", [
        "This is to certify that [Your Name] ([Your Roll Number]) of the Centre for Computer Science and Applications, Dibrugarh University, Dibrugarh has carried out the project work in a satisfactory manner to warrant its acceptance and has defended it successfully. I wish the student success in future endeavors.",
        "EXAMINERS:",
        "1. NAME............................................. Signature.............................................",
        "2. NAME............................................. Signature.............................................",
        "3. NAME............................................. Signature.............................................",
        "4. NAME............................................. Signature.............................................",
    ])
    front_page(doc, "DECLARATION", [
        f"I hereby declare that this project work \"{APP_NAME}\" submitted to Dibrugarh University, Dibrugarh, Assam, in partial fulfilment of the requirement for the Degree of Bachelor of Computer Application is an original work done by me and has not been submitted for the award of any other degree, diploma, or certificate.",
        "I assert that the statements made and conclusions drawn are an outcome of the project work. I further declare that, to the best of my knowledge and belief, this project report does not contain any part of any work that has been submitted for the award of any other degree, diploma, or certificate in Dibrugarh University.",
    ], ["[Your Name]", "Roll No.: [Your Roll Number]", "Reg. No.: [Your Registration Number]", f"{DEPARTMENT},", UNIVERSITY])
    front_page(doc, "ACKNOWLEDGMENT", [
        f"I express my sincere gratitude to all those who supported and guided me throughout the development of my final year project, \"{APP_NAME}\". This project has been a valuable learning experience that enhanced my technical knowledge, problem-solving ability, and software development skills.",
        "I would like to thank the Centre for Computer Science and Applications for providing the necessary academic environment, resources, and encouragement required for the successful completion of this project.",
        f"I am deeply grateful to my project guide, {GUIDE}, {GUIDE_ROLE}, for continuous guidance, encouragement, constructive suggestions, and valuable feedback throughout the development process.",
        f"I also extend my sincere thanks to {CHAIR}, Chairperson, Centre for Computer Science and Applications, Dibrugarh University, for administrative support and encouragement. I am thankful to all faculty members of the department for providing the knowledge and skills that formed the foundation for this work.",
        "I acknowledge the Flutter, Firebase, Cloudinary, Syncfusion, and open-source developer communities whose documentation and learning resources helped during development. Finally, I express heartfelt gratitude to my family, classmates, and friends for their support and cooperation.",
    ], ["[Your Name]", "Roll No.: [Your Roll Number]", "BCA 6th Semester", f"{DEPARTMENT},", UNIVERSITY])
    add_abstract(doc)
    add_contents(doc, chapter_pages)
    add_chapters(doc)
    doc.save(out)


def render_docx(docx_path: Path) -> Path | None:
    soffice = shutil.which("soffice") or shutil.which("libreoffice")
    if not soffice:
        return None
    PDF_OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        soffice,
        "--headless",
        "--convert-to",
        "pdf",
        "--outdir",
        str(PDF_OUT),
        str(docx_path),
    ], check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return PDF_OUT / f"{docx_path.stem}.pdf"


def compute_chapter_pages(pdf_path: Path) -> dict[str, int]:
    try:
        from pypdf import PdfReader
    except Exception:
        return {}
    reader = PdfReader(str(pdf_path))
    pages: dict[str, int] = {}
    for idx, page in enumerate(reader.pages):
        text = page.extract_text() or ""
        for title, _ in chapters:
            if title in text and title not in pages:
                pages[title] = idx + 1
    if not pages:
        return {}
    first_chapter_page = pages.get(chapters[0][0], 1)
    return {title: page - first_chapter_page + 1 for title, page in pages.items()}


def main() -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    draft = TMP / "draft_report.docx"
    build_doc(None, draft)
    chapter_pages: dict[str, int] = {
        "CHAPTER 1: INTRODUCTION": 1,
        "CHAPTER 2: OBJECTIVES & SCOPE": 3,
        "CHAPTER 3: THEORETICAL BACKGROUND": 5,
        "CHAPTER 4: DEFINITION OF THE PROBLEM": 8,
        "CHAPTER 5: SYSTEM ANALYSIS & DESIGN VIS-A-VIS USER REQUIREMENTS": 10,
        "CHAPTER 6: SYSTEM PLANNING": 13,
        "CHAPTER 7: PROCESS LOGIC OF EACH MODULE": 15,
        "CHAPTER 8: METHODOLOGY & SYSTEM IMPLEMENTATION": 19,
        "CHAPTER 9: DETAILS OF HARDWARE AND SOFTWARE USED": 22,
        "CHAPTER 10: SYSTEM MAINTENANCE AND EVALUATION": 24,
        "CHAPTER 11: COST AND BENEFIT ANALYSIS": 26,
        "CHAPTER 12: PROJECT DEVELOPMENT LIFE CYCLE": 28,
        "CHAPTER 13: DATABASE DESIGN AND STRUCTURE": 30,
        "CHAPTER 14: TESTING METHODOLOGY AND REPORTS": 33,
        "CHAPTER 15: USER MANUAL / OPERATIONAL INSTRUCTIONS": 35,
        "CHAPTER 16: FUTURE SCOPE": 38,
        "CHAPTER 17: CONCLUSION": 40,
        "CHAPTER 18: BIBLIOGRAPHY & REFERENCES": 41,
    }
    pdf = render_docx(draft)
    if pdf and pdf.exists():
        rendered_pages = compute_chapter_pages(pdf)
        if rendered_pages:
            chapter_pages = rendered_pages
    build_doc(chapter_pages, OUT)
    print(OUT)


if __name__ == "__main__":
    main()
