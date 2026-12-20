# Rebilion

**A campus complaint management and communication application built with Flutter and Supabase.**

Rebilion provides a digital platform for students and college staff to manage campus complaints, communicate important updates, and improve accountability.

**Current release:** Android — [Download Rebilion v1.0.0](https://github.com/rishand-m/Rebilion/releases/latest)

## Features

### Student Features
- Student authentication and dashboard.
- Submit academic complaints.
- Submit infrastructure complaints.
- View and track submitted complaints.
- Vote and comment on infrastructure complaints.
- Attach photos to complaints.
- Access campus notices.

### Staff Features
- Role-based staff access.
- View and manage complaints.
- Review academic and infrastructure issues.
- Update complaint statuses.
- Publish and manage notices.
- Role-based complaint escalation.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application framework |
| Dart | Application programming language |
| Supabase | Backend, authentication and database |
| PostgreSQL | Database |
| Supabase Storage | Complaint photo attachments |
| Material 3 | User interface design |

## Architecture Overview

Rebilion follows a client-backend architecture.

- **Frontend:** Flutter application.
- **Backend:** Supabase services.
- **Authentication:** Supabase Auth.
- **Database:** PostgreSQL.
- **File storage:** Supabase Storage.

## Supported Platforms

| Platform | Status |
|---|---|
| Android | Released |
| iOS | Not yet verified |
| Linux | Not yet verified |
| Windows | Not yet verified |
| Web | Not yet verified |
| macOS | Not yet verified |

The project uses Flutter, but platform support is not claimed until builds and testing are completed.

## Getting Started

### Prerequisites
- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- A Supabase project

### Installation

1. Clone the repository:

   ```bash
   git clone https://github.com/rishand-m/Rebilion.git
   ```

2. Navigate into the project:

   ```bash
   cd Rebilion
   ```

3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. Configure your Supabase credentials using the project's configuration example.

5. Run the application with your development configuration:

   ```bash
   flutter run --dart-define-from-file=config/dev.json
   ```

**Important:** Never commit private credentials, service-role keys, or your local development configuration file. Configure Supabase database policies and storage permissions before deployment.

## Download

The latest Android release is available here:

[Rebilion v1.0.0 — GitHub Releases](https://github.com/rishand-m/Rebilion/releases/latest)

Download the APK and install it on a compatible Android device.

## Project Status

Rebilion v1.0.0 has been published with an Android release.

Additional platform builds, testing, and improvements are planned.

## Future Improvements

- Complete multi-platform testing.
- Improve notification functionality.
- Expand complaint analytics.
- Improve administrative reporting.
- Enhance application security and performance.

## License

No open-source license has been specified yet. All rights remain with the project owner unless a license is added.

---

**Rebilion — Better communication. Better campus management.**
