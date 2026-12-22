<div align="center">

<img src="docs/images/cover.png" alt="Mafqood Cover Banner" width="100%" />

<br />

# 🔍 مفقود | Mafqood

**منصة طلابية ذكية لإدارة المفقودات والمعثورات داخل الحرم الجامعي — Smart Campus Lost & Found Platform**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20FCM-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Tests](https://img.shields.io/badge/Tests-28%2F28%20Passing-10B981?style=for-the-badge&logo=checkmarx&logoColor=white)](#-%D8%A7%D9%84%D8%A7%D8%AE%D8%AA%D8%A8%D8%A7%D8%B1%D8%A7%D8%AA-%D9%88%D8%A7%D9%84%D8%AA%D8%B4%D8%BA%D9%8A%D9%84--testing--getting-started)
[![Release APK](https://img.shields.io/badge/Download-Android%20APK-14B8A6?style=for-the-badge&logo=android&logoColor=white)](https://github.com/YousefEl-Basuony/Mafqood/releases/tag/Mafqood)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue?style=for-the-badge)](LICENSE)

**Package / Application ID:** `com.mafqoodteam.mafqood` • **Team Guide PDF:** [`docs/Mafqood_Team_Guide.pdf`](docs/Mafqood_Team_Guide.pdf)

</div>

---

## 💡 نظرة عامة | Overview

**مفقود (Mafqood)** هو تطبيق موبايل مبني بـ **Flutter** و**Firebase** يربط بين الطلبة اللي ضاعت منهم متعلقاتهم الشخصية (محافظ، موبايلات، مفاتيح، شنط، بطاقات وكارنيهات) والزملاء اللي لاقوها جوه الأكاديمية.  
التطبيق بيوفّر **مطابقة تلقائية ثنائية الاتجاه**، **حماية لصور المعثورات بالتمويه (Blur) مع خيار إظهارها للكارنيهات**، **طلب استلام وموافقة من الواجد**، **محادثة آمنة بالصوت والصور** من غير كشف أرقام الهواتف، **إشعارات فورية (FCM)**، **تحديثات مباشرة (OTA)**، و**لوحة تحكم إدارة محمية**.

---

## 📱 لقطات حقيقية من التطبيق | App Screenshots

### 1. البداية والمصادقة (Onboarding & Authentication)
<div align="center">
<table>
  <tr>
    <td align="center" width="33%"><img src="docs/images/screenshots/onboarding.jpg" width="230" alt="Onboarding Screen"/><br/><sub><b>شاشات التعريف بالتطبيق</b></sub></td>
    <td align="center" width="33%"><img src="docs/images/screenshots/login.jpg" width="230" alt="Login Screen"/><br/><sub><b>تسجيل الدخول + Google</b></sub></td>
    <td align="center" width="33%"><img src="docs/images/screenshots/register.jpg" width="230" alt="Register Screen"/><br/><sub><b>إنشاء حساب جديد</b></sub></td>
  </tr>
</table>
</div>

### 2. الرئيسية والإبلاغ السريع (Home Feed & Report Form)
<div align="center">
<table>
  <tr>
    <td align="center" width="50%"><img src="docs/images/screenshots/home_dark.jpg" width="250" alt="Home Dark"/><br/><sub><b>الرئيسية — الوضع الليلي (Dark Mode)</b></sub></td>
    <td align="center" width="50%"><img src="docs/images/screenshots/home_light.jpg" width="250" alt="Home Light"/><br/><sub><b>الرئيسية — الوضع الفاتح (Light Mode)</b></sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="docs/images/screenshots/report_lost.jpg" width="250" alt="Report Lost"/><br/><sub><b>بلاغ «ضاع منك حاجة؟» (مفقود)</b></sub></td>
    <td align="center" width="50%"><img src="docs/images/screenshots/report_found.jpg" width="250" alt="Report Found"/><br/><sub><b>بلاغ «لاقيت حاجة؟» (مع خيار Blur)</b></sub></td>
  </tr>
</table>
</div>

### 3. التطابقات، الشات الآمن، حسابي والإعدادات (Matches, Chat, Profile & Settings)
<div align="center">
<table>
  <tr>
    <td align="center" width="50%"><img src="docs/images/screenshots/smart_matches.jpg" width="250" alt="Smart Matches"/><br/><sub><b>التطابقات الذكية + تنبيه فوري (99%)</b></sub></td>
    <td align="center" width="50%"><img src="docs/images/screenshots/safe_chat.jpg" width="250" alt="Safe Chat"/><br/><sub><b>الشات الآمن (رسائل + صور + صوت)</b></sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="docs/images/screenshots/my_profile.jpg" width="250" alt="My Profile"/><br/><sub><b>حسابي وإدارة البلاغات النشطة</b></sub></td>
    <td align="center" width="50%"><img src="docs/images/screenshots/settings.jpg" width="250" alt="Settings"/><br/><sub><b>الإعدادات، اللغة، والتحديثات (OTA)</b></sub></td>
  </tr>
</table>
</div>

### 4. لوحة تحكم الإدارة (Admin Dashboard)
<div align="center">
<table>
  <tr>
    <td align="center" width="33%"><img src="docs/images/screenshots/admin_lock.jpg" width="230" alt="Admin Lock"/><br/><sub><b>بوابة كلمة المرور (SHA-256)</b></sub></td>
    <td align="center" width="33%"><img src="docs/images/screenshots/admin_reports.jpg" width="230" alt="Admin Reports"/><br/><sub><b>إدارة البلاغات والإحصائيات</b></sub></td>
    <td align="center" width="33%"><img src="docs/images/screenshots/admin_notifications.jpg" width="230" alt="Admin Broadcast"/><br/><sub><b>بث الإشعارات للطلاب</b></sub></td>
  </tr>
</table>
</div>

---

## ✨ المميزات الرئيسية | Key Features

| الميزة | الوصف |
| :--- | :--- |
| 📝 **الإبلاغ السريع (Lost & Found)** | فورم ذكية باختيار نوع البلاغ (`ضاع منك حاجة؟` / `لاقيت حاجة؟`)، الفئة، اللون، موقع داخل الأكاديمية، التاريخ، والصور من الكاميرا أو المعرض. |
| 🫧 **حماية صور المعثورات (Blur Switch)** | صور بلاغات **معثور عليه** بتظهر مموهة تلقائياً (حتى عند التكبير) لمنع استغلال التفاصيل، مع **Switch** لإظهارها بوضوح في حالات مثل الكارنيهات. |
| 🤝 **التطابق وطلبات الاستلام** | مطابقة تلقائية ثنائية الاتجاه مع نسبة مئوية (`99%`)، ونظام **طلب استلام ← موافقة وتأكيد تسليم من الواجد** لمنع إغلاق البلاغ بالخطأ. |
| 💬 **الشات الآمن (Safe Chat)** | محادثة لحظية بالرسائل النصية، عدة صور، والرسائل الصوتية، مع ردود سريعة، علامات القراءة (`✓ / ✓✓`)، وحالة النشاط بتوقيت 12 ساعة. |
| 🔔 **إشعارات FCM فورية + مركز تنبيهات** | Cloud Functions (`europe-west1`) تبعت Push Notifications حقيقية عند التطابق، الرسائل، طلبات الاستلام، أو إشعارات الإدارة مع زر حذف/مسح. |
| 🛡️ **لوحة تحكم الإدارة (Admin)** | محمية ببصمة **SHA-256** (`SecurityHash`) لإدارة البلاغات والمستخدمين وإرسال إشعارات جماعية أو فردية وتحديث كلمة مرور الأدمن. |
| 🔄 **تحديثات تلقائية (OTA)** | فحص تلقائي لآخر إصدار APK متوافق مع معمارية الموبايل عبر GitHub Releases (`AppUpdateService`). |
| 🌓 **Dark Charcoal & Light UI + لغتين** | تصميم عصري مريح للعين بشريط تنقل عائم (`Floating Pill Bottom Bar`) ودعم كامل للعربية (`RTL`) والإنجليزية (`LTR`) بخط `Cairo`. |

---

## 🏛️ المعمارية الهندسية وتقسيم الكود | Architecture & Folder Structure

المشروع مبني بنمط **Layered Architecture + Repository Pattern + Provider** لفصل واجهة المستخدم تماماً عن مصادر البيانات (`Firebase` / `Fake Offline Repositories`):

```mermaid
flowchart LR
    UI["Presentation Layer\n(lib/screens + ui + navigation)"] --> Providers["Provider State Management\n(Auth / Mafqood / Settings)"]
    Providers --> Repo["Abstract Repositories\n(AuthRepository / MafqoodRepository)"]
    Repo --> FB["Firebase Implementations\n(Auth, Firestore, FCM)"]
    Repo --> Fake["Fake Repositories\n(Offline & Automated Testing)"]
    Providers --> Local["Local Persistence\n(SharedPreferences)"]
```

### هيكل المجلدات (`lib/`, `functions/`, `test/`, `docs/`)

```text
Mafqood/
├── lib/
│   ├── main.dart                         # App entry, instant hydration & background service warm-up
│   ├── core/
│   │   ├── data/                         # campus_locations.dart & mock_data_provider.dart
│   │   ├── localization/                 # app_strings.dart (AR/EN strings, 12h time, category icons)
│   │   ├── models/                       # AppUser, ReportItem, MatchResult, ChatMessage, AppNotification
│   │   ├── theme/                        # app_colors.dart & app_theme.dart (Dark Charcoal + Light Mode)
│   │   └── utils/                        # security_hash.dart (Pure-Dart SHA-256 passcode hashing)
│   ├── data/
│   │   ├── local/                        # app_settings_manager.dart & saved_account_manager.dart
│   │   ├── repositories/                 # auth_repository.dart & mafqood_repository.dart
│   │   └── services/                     # push_notification_service.dart & app_update_service.dart
│   ├── navigation/                       # app_routes.dart, app_router.dart & main_app_shell.dart
│   ├── ui/widgets/                       # AppCard, AppScreenContainer, MafqoodNetworkImage (Blur), ...
│   └── screens/                          # Team screens organized cleanly per developer
│       ├── auth_profile_mahmoud/         # Mahmoud Abo El-Nady (5 screens)
│       ├── reports_abdelrahman/          # Abdelrahman Mohamed (4 screens)
│       ├── Yousef_Screens/               # Yousef Mohamed El-Basuony (5 screens + smart_ui_kit)
│       └── settings/                     # Shared SettingsScreen
├── functions/                            # Firebase Cloud Functions v2 (FCM Push triggers)
├── firestore.rules                       # Hardened Firestore security rules (Chat, Matches, Reports, Users)
├── test/                                 # 6 test files (28 unit & widget tests)
└── docs/                                 # Mafqood_Team_Guide.pdf & README media
```

---

## 👥 فريق العمل وتوزيع المسؤوليات | Team & Ownership

| العضو | الدور | المجلد والمسؤولية |
| :--- | :--- | :--- |
| **يوسف محمد البسيوني**<br>*(Yousef Mohamed El-Basuony)* | Team Lead, Architecture & Smart Backend | `lib/screens/Yousef_Screens/` + `lib/data/` + `lib/core/` + `functions/`<br>• `smart_matches_screen.dart` • `chats_inbox_screen.dart`<br>• `safe_chat_screen.dart` • `notifications_screen.dart`<br>• `admin_dashboard_screen.dart` |
| **عبدالرحمن محمد**<br>*(Abdelrahman Mohamed)* | Reports, Search UI & Backend Co-dev | `lib/screens/reports_abdelrahman/` + دعم `MafqoodRepository`<br>• `home_feed_screen.dart` • `report_item_screen.dart`<br>• `search_filter_screen.dart` • `item_details_screen.dart` |
| **محمود أبو النادي**<br>*(Mahmoud Abo El-Nady)* | Auth, Onboarding & Profile UI | `lib/screens/auth_profile_mahmoud/`<br>• `splash_screen.dart` • `onboarding_screen.dart`<br>• `login_screen.dart` • `register_screen.dart`<br>• `my_profile_screen.dart` |

> **الشاشة المشتركة:** [`lib/screens/settings/settings_screen.dart`](lib/screens/settings/settings_screen.dart) — التحكم في الإشعارات، Dark/Light Mode، اللغة، فحص التحديثات، وقسم عن الفريق.  
> 📄 **دليل توزيع المهام والتحضير للمناقشة:** [`docs/Mafqood_Team_Guide.pdf`](docs/Mafqood_Team_Guide.pdf)

---

## 🧪 الاختبارات والتشغيل | Testing & Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Static analysis (0 issues)
flutter analyze

# 3. Run all 28 unit & widget tests
flutter test

# 4. Run app on emulator / device
flutter run

# 5. Build lean split Release APKs (~22.9 MB for arm64-v8a)
flutter build apk --release --split-per-abi
```

### تغطية الاختبارات (`test/` — 28/28 Passing)
- **`test/repository_and_matching_test.dart`**: المطابقة ثنائية الاتجاه، طلب الاستلام ورفض/قبول الواجد، الحذف التتابعي للبلاغ والشات، علامات القراءة وعداد الشات، حذف الإشعارات، وتوقيت 12 ساعة.
- **`test/screens_full_test.dart`**: اختبارات رسم وتفاعل كل شاشات الفريق، سويتش التمويه (Blur)، تسجيل الخروج بدون تعليق، وقفل/فتح لوحة الإدارة.
- **`test/app_smoke_test.dart`**: شريط التنقل العائم (`Floating Pill`)، الإعدادات، واستمرار الـ Blur عند التكبير.
- **`test/security_hash_test.dart`**, **`test/app_update_service_test.dart`**, **`test/widget_test.dart`**: التحقق من بصمة SHA-256، مطابقة نسخ GitHub Releases OTA، والثيمين.

---

## 📐 المخططات الهندسية للنظام | System Diagrams

### 1. مخطط جانت الزمني (Gantt Chart — 6 Weeks)
```mermaid
gantt
    title Mafqood 6-Week Project Timeline
    dateFormat  YYYY-MM-DD
    section Planning & Core
    A. Analysis & System Diagrams       :a1, 2026-11-01, 7d
    B. Architecture, Models & Theme     :b1, after a1, 7d
    section UI & Features
    C. Auth & Profile UI (Mahmoud)      :c1, after b1, 14d
    D. Reports & Search UI (Abdelrahman):d1, after b1, 14d
    E. Smart Match, Chat, Admin (Yousef):e1, after b1, 14d
    section Integration & Release
    F. Firebase, FCM, OTA & Security    :f1, after e1, 7d
    G. Testing (28 Tests) & APK Release :g1, after f1, 7d
```

### 2. المسار الحرج (Critical Path Method — CPM)
```mermaid
flowchart LR
    A["A: Analysis (1W)"] --> B["B: Core Arch (1W)"]
    B --> C["C: Auth UI (2W)"]
    B --> D["D: Reports UI (2W)"]
    B --> E["E: Smart & Chat (2W)"]
    C --> F["F: Firebase & Security (1W)"]
    D --> F
    E --> F
    F --> G["G: Testing & APK (1W)"]

    style A fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style B fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style E fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style F fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style G fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
```

### 3. مخطط السياق (Context Diagram — DFD Level 0)
```mermaid
flowchart LR
    User["User (Owner / Finder)"] -->|Report, Search, Claim, Safe Chat| Sys(("0.0 Mafqood System"))
    Sys -->|Matches, Claims & FCM Alerts| User
    Admin["Admin (Moderator)"] -->|Approve / Delete / Broadcast| Sys
    Sys -->|Analytics & Reports| Admin
    Sys -->|Auth, Data & Push Triggers| FB["Firebase (Auth, Firestore, Functions)"]
    FB -->|Real-time Streams & FCM| Sys
```

### 4. مخطط تدفق البيانات (DFD Level 1)
```mermaid
flowchart TD
    P1(["1.0 Auth & Profile"]) --> D1[("D1: Users")]
    P2(["2.0 Manage Reports"]) --> D2[("D2: Reports")]
    P2 -->|New Report| P3(["3.0 Smart Matching & Claims"])
    D2 -->|Opposite Reports| P3
    P3 --> D3[("D3: Matches")]
    P3 -->|Match / Claim Alert| P4(["4.0 Safe Chat & Notifications"])
    P4 --> D4[("D4: Chats & Alerts")]
```

### 5. مخطط حالات الاستخدام (Use Case Diagram)
```mermaid
flowchart LR
    Owner(["Lost Owner"]) --> UC1(["Sign In / Manage Profile"])
    Owner --> UC2(["Post Lost Report"])
    Owner --> UC3(["Send Claim Request"])
    Finder(["Finder"]) --> UC4(["Post Found Report (Optional Blur)"])
    Finder --> UC5(["Accept / Decline Claim & Handover"])
    Owner & Finder --> UC6(["Safe Chat (Text, Photos, Voice)"])
    Admin(["Admin"]) --> UC7(["Moderate Reports & Broadcast Alerts"])
```

### 6. مخطط الفئات (Class Diagram — Dart Models)
```mermaid
classDiagram
    class AppUser {
        +String uid
        +String name
        +String email
        +String phone
        +String department
        +String role
        +bool isOnline
        +bool isAdmin
    }
    class ReportItem {
        +String id
        +String userId
        +ReportType type
        +ItemCategory category
        +String title
        +String color
        +String location
        +bool blurImage
        +ReportStatus status
        +bool shouldBlurPhoto
    }
    class MatchResult {
        +String id
        +String lostReportId
        +String foundReportId
        +int matchPercentage
        +MatchStatus status
    }
    class ChatMessage {
        +String id
        +String chatId
        +String senderId
        +String text
        +String imageUrl
        +String audioUrl
        +bool isRead
        +DateTime timestamp
    }
    class AppNotification {
        +String id
        +String userId
        +String title
        +NotificationType type
        +bool isRead
    }
    AppUser "1" --> "0..*" ReportItem : creates
    ReportItem "1" --> "0..*" MatchResult : matches
    MatchResult "1" --> "0..*" ChatMessage : opens
    MatchResult "1" --> "0..*" AppNotification : triggers
```

### 7. مخطط قاعدة البيانات (ERD Diagram)
```mermaid
erDiagram
    USER ||--o{ REPORT : creates
    REPORT ||--o{ MATCH : participates
    MATCH ||--o{ CHAT_MESSAGE : generates
    USER ||--o{ NOTIFICATION : receives

    USER {
        string User_ID PK
        string Name
        string Email
        string Department
        string Role
    }
    REPORT {
        string Report_ID PK
        string User_ID FK
        string Type
        string Category
        string Location
        bool Blur_Image
    }
    MATCH {
        string Match_ID PK
        string Lost_ID FK
        string Found_ID FK
        int Match_Score
        string Status
    }
    CHAT_MESSAGE {
        string Message_ID PK
        string Chat_ID
        string Sender_ID FK
        string Text
        bool Is_Read
    }
    NOTIFICATION {
        string Notif_ID PK
        string User_ID FK
        string Title
        bool Is_Read
    }
```

### 8. مخطط التسلسل (Sequence Diagram — Claim & Handover Flow)
```mermaid
sequenceDiagram
    actor Owner as Lost Owner
    actor Finder as Finder
    participant UI as Flutter UI
    participant Repo as MafqoodRepository
    participant DB as Cloud Firestore & FCM

    Owner->>UI: Submit Lost Report
    Finder->>UI: Submit Found Report (Blur ON/OFF)
    UI->>Repo: createReport()
    Repo->>DB: Save Report & Run Smart Matching
    DB-->>Owner: Match Notification (99%)
    DB-->>Finder: Match Notification (99%)
    Owner->>UI: Send Claim Request & Open Safe Chat
    UI->>Repo: requestMatchClaim(matchId)
    Repo->>DB: Update status = claimRequested + Notify Finder
    Finder->>UI: Verify in Chat & Accept Handover
    UI->>Repo: confirmMatch(matchId)
    Repo->>DB: Mark both Reports found + Delete Match + Notify Owner
```

### 9. مخطط النشاط (Activity Diagram)
```mermaid
flowchart TD
    Start(("Start")) --> Login["User Signs In"]
    Login --> Select["Choose Lost or Found"]
    Select --> Fill["Fill Details, Campus Location & Photo"]
    Fill --> Save["Save Report to Firestore"]
    Save --> Check{"Smart Match Found?"}
    Check -->|Yes| Claim["Lost Owner Requests Claim & Opens Safe Chat"]
    Claim --> Accept{"Finder Verifies & Accepts?"}
    Accept -->|Yes| Done["Both Reports Closed & Match Cleaned"]
    Accept -->|No| Chat["Continue Chat / Keep Searching"]
    Check -->|No| End(("Wait for Alerts"))
    Done --> End
```

---

## 📄 الترخيص | License

هذا المشروع مرخّص تحت رخصة **MIT License** — راجع ملف [LICENSE](LICENSE) لمزيد من التفاصيل.
