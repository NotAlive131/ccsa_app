# A Synopsis

## ON

# CCSA Academic Management Application

in partial fulfilment for the minor project of

**BACHELOR OF COMPUTER APPLICATION**

**CENTRE FOR COMPUTER SCIENCE AND APPLICATIONS**  
**DIBRUGARH UNIVERSITY**  
**DIBRUGARH-786004, ASSAM**  
**Batch (2023-2026)**

Submitted by:  
**[Your Name]**  
**Exam Roll No: [Your Roll Number]**  
**BCA 6th Semester**

---

## 1. Introduction

Educational institutions increasingly depend on digital platforms to manage academic communication, attendance, assignments, timetables, and student-teacher interaction. In many colleges, these activities are still distributed across notice boards, messaging apps, paper registers, and separate files, which makes communication slow and record management difficult.

The **CCSA Academic Management Application** is a mobile application developed to support the day-to-day academic workflow of the Centre for Computer Science and Applications. The application provides a unified platform for students and teachers where important activities such as login-based access, announcements, attendance monitoring, group communication, timetable viewing, and assignment management can be handled from a single app.

This project has been developed using **Flutter** for cross-platform mobile application development and **Firebase** as the backend service. It follows a role-based design in which students and teachers receive different dashboards and features according to their responsibilities. The project demonstrates the practical use of mobile development, cloud database integration, authentication, file handling, and real-time communication in an educational context.

## 2. Problem Statement

Academic information in many institutions is often handled manually or through disconnected systems. Students may miss important notices, assignments may not be distributed in an organized way, attendance records may remain difficult to track, and communication between students and teachers may depend on third-party messaging platforms.

There is a need for a **simple, centralized, and institution-focused mobile application** that can streamline these academic activities. The proposed CCSA Academic Management Application addresses this problem by bringing essential academic services into one system that is easy to access and manage on a smartphone.

## 3. Objectives of the Project

The major objectives of this project are:

1. To develop a role-based mobile application for students and teachers.
2. To provide secure user authentication using Firebase Authentication.
3. To display personalized student and teacher dashboards after login.
4. To enable teachers to create and manage assignments with deadlines and PDF attachments.
5. To allow students to view assignments relevant to their semester or group.
6. To maintain and display attendance information in an organized manner.
7. To provide timetable viewing for students and teachers.
8. To support announcement posting and viewing within the institution.
9. To enable group-based communication through real-time chat.
10. To reduce dependency on manual notices, paper registers, and separate communication tools.

## 4. Scope of the Project

The scope of the project is focused on academic management for the Centre for Computer Science and Applications. The application supports the following core operations:

1. Student login and teacher login through a common authentication interface.
2. Student dashboard showing assignments, attendance, notices, and current schedule.
3. Teacher dashboard with quick access to assignments, announcements, groups, timetable, and attendance.
4. Group-based messaging between students and teachers.
5. Announcement publishing for authorized users such as teachers or class representatives.
6. Assignment creation with deadline and PDF upload support.
7. Attendance viewing for students and attendance-taking support for teachers.
8. Weekly and daily timetable display.
9. File and image sharing through integrated cloud storage support.

The present version is designed mainly for academic workflow management and can be extended later with features like push notifications, admin controls, analytics, and offline support.

## 5. Tools and Technologies Used

The development of this project uses the following tools and technologies:

1. **Flutter** for mobile app development.
2. **Dart** as the programming language.
3. **Firebase Authentication** for secure login and role-based access.
4. **Cloud Firestore** for storing users, assignments, announcements, groups, attendance, and timetable data.
5. **Firebase Storage / Cloud-based file hosting** for managing uploaded resources.
6. **Cloudinary** for image and file upload handling.
7. **HTTP package** for API-based file upload requests.
8. **Image Picker** for selecting images from the device.
9. **File Picker** for selecting PDF files.
10. **Syncfusion PDF Viewer** for viewing PDF documents within the app.
11. **Android Studio / Flutter SDK** as the development environment.

## 6. System Design / Module Description

The application is divided into several functional modules:

### 6.1 Authentication Module

This module provides login access for both students and teachers. It validates credentials using Firebase Authentication and then checks the user role from Firestore to route the user to the correct dashboard.

### 6.2 Student Module

The student module provides:

1. Student home dashboard
2. Attendance overview
3. Assignment list and details
4. Timetable viewing
5. Group access
6. Announcement feed

It also supports mandatory password change flow where required.

### 6.3 Teacher Module

The teacher module provides:

1. Teacher dashboard
2. Assignment creation and management
3. Attendance-taking support
4. Group access
5. Timetable viewing
6. Announcement publishing and navigation

### 6.4 Announcement Module

Authorized users can add, edit, or delete announcements. Students can view the latest institutional updates from a single screen.

### 6.5 Assignment Module

Teachers can create assignments, attach PDF files, select the relevant group, and set deadlines. Students can view these assignments according to their semester or assigned groups.

### 6.6 Attendance Module

Attendance records are stored in Firestore and presented to students as overall and subject-wise attendance. Teachers can initiate attendance actions for active classes.

### 6.7 Group Chat Module

The application supports real-time group communication where users can send text messages and image messages within subject or semester groups.

### 6.8 Timetable Module

Students can view today’s schedule and the weekly timetable. Teachers can also view their schedule for classes.

## 7. Methodology

The project follows a practical and modular development methodology:

1. Requirement analysis was carried out to identify the common academic tasks faced by students and teachers.
2. The system was divided into modules such as authentication, assignments, announcements, attendance, timetable, and communication.
3. The user interface was designed separately for students and teachers.
4. Firebase services were integrated for authentication and cloud database support.
5. Real-time data flow was implemented using Firestore streams.
6. File upload and image sharing functionality were added using Cloudinary and relevant Flutter packages.
7. Individual modules were tested and integrated into a single application.

This modular approach improves maintainability, reuse, and future expansion of the project.

## 8. Feasibility Study

### 8.1 Technical Feasibility

The project is technically feasible because Flutter provides a strong framework for cross-platform mobile development, while Firebase offers reliable backend services for authentication and cloud database management. The required features such as real-time updates, file upload, chat, and document viewing are well supported by the selected technology stack.

### 8.2 Economic Feasibility

The project is economically feasible because the main tools and frameworks used in development are free or available under student-friendly usage models. Flutter, Dart, Firebase starter services, and most supporting packages reduce the overall development cost.

### 8.3 Operational Feasibility

The application is operationally feasible because students and teachers are already familiar with smartphones and app-based workflows. The interface is straightforward, and the system is designed to reduce manual effort rather than introduce complexity.

## 9. Applications of the Project

The project can be applied in the following areas:

1. College-level academic communication
2. Assignment distribution and submission guidance
3. Digital attendance monitoring
4. Timetable access for students and teachers
5. Department-level notice circulation
6. Group-based academic discussion
7. Centralized academic record visibility

It can also serve as a base model for similar departmental or institutional academic management applications.

## 10. Limitations of the Project

The current project has some limitations:

1. The system depends on internet connectivity for most real-time features.
2. The current implementation is mainly focused on student and teacher roles and does not fully implement a dedicated admin panel.
3. Offline synchronization is not available.
4. Push notification integration is not fully implemented.
5. Advanced analytics and report generation features are not included in the current version.
6. The project is tailored to the present institutional workflow and may require schema changes for broader deployment.

These limitations are acceptable considering the academic scope of the project and can be addressed in future versions.

## 11. Conclusion

The **CCSA Academic Management Application** provides a practical and efficient mobile-based solution for managing key academic activities within the department. It successfully combines authentication, announcements, assignments, attendance, timetable viewing, and group communication into one integrated platform.

The project demonstrates the effective use of Flutter and Firebase for building a real-world educational application. It reduces manual effort, improves accessibility of academic information, and strengthens coordination between students and teachers. The system also offers strong future potential for expansion into a more comprehensive campus management platform.
