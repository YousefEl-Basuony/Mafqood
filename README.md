<div align="center">

# 🔍 مفقود | Mafqood

**منصة محلية ذكية للمفقودات والمعثورات — Smart Local Lost & Found Platform**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![State Management](https://img.shields.io/badge/State-Provider-14B8A6)](https://pub.dev/packages/provider)
[![Architecture](https://img.shields.io/badge/Architecture-Clean%20Repository-1A2B4C)](#%EF%B8%8F-architecture--folder-structure)

**Package / Application ID:** `com.mafqoodteam.mafqood`

</div>

---

## 💡 نظرة عامة | Overview

**مفقود (Mafqood)** هو تطبيق موبايل محلي يربط بين الأشخاص الذين فقدوا ممتلكاتهم الشخصية (محافظ، هواتف، مفاتيح، شنط، بطاقات) والأشخاص الذين عثروا عليها، باستخدام **خوارزمية مطابقة ذكية (Smart Matching)**، و**محادثة آمنة داخل التطبيق (Safe Chat)** دون كشف البيانات الشخصية، و**إشعارات فورية**، بالإضافة إلى **لوحة تحكم للإدارة (Admin Dashboard)**.

---

## ✨ المميزات الرئيسية | Key Features

| الميزة | الوصف |
| :--- | :--- |
| 📝 **الإبلاغ السريع (Lost & Found)** | إنشاء بلاغ مفقود أو معثور عليه بالنوع، الفئة، اللون، الوصف، الموقع، التاريخ، والصورة. |
| 🔎 **البحث والفلترة الفورية** | بحث بالكلمات المفتاحية أو الموقع مع Filter Chips للفئات (`wallet`, `phone`, `keys`, `bag`, `cards`, `other`). |
| 🤖 **المطابقة الذكية (Smart Matching)** | مقارنة تلقائية بين بلاغات المفقودات والمعثورات وإظهار نسبة التطابق (مثل `92% Match`) مع تنبيه فوري للطرفين. |
| 💬 **الشات الآمن (Safe Chat)** | محادثة ثنائية في الوقت الفعلي لتنسيق تسليم المفقودات دون مشاركة أرقام الهواتف أو البيانات الحساسة. |
| 🔔 **مركز الإشعارات** | تنبيهات فورية مصنفة زمنياً (**اليوم / أمس**) عند وجود تطابق جديد، رسالة جديدة، أو اعتماد بلاغ. |
| 🛡️ **لوحة تحكم الإدارة (Admin)** | متابعة إحصائيات البلاغات النشطة والمكتملة والمعلقة، مع صلاحية الموافقة أو الحذف. |
| 🌍 **ثنائي اللغة والثيمين** | دعم كامل للعربية (`RTL`) والإنجليزية (`LTR`) بخط `Cairo`، مع **Light & Dark Mode** وحفظ التفضيلات محلياً. |

---

## 🎨 الهوية البصرية | Design System

| العنصر | Light Mode | Dark Mode | الاستخدام |
| :--- | :--- | :--- | :--- |
| **Primary (Navy)** | `#1A2B4C` | `#0F172A` | الهوية الأساسية وخلفيات الداكن |
| **Accent (Turquoise)** | `#0D9488` | `#14B8A6` | الأزرار، الشارات، والتفاصيل التفاعلية |
| **Semantic (Lost / Found)** | `#EF4444` / `#10B981` | `#EF4444` / `#10B981` | تمييز بلاغات المفقود والمعثور عليه |
| **Typography** | `Cairo` (`google_fonts`) | `Cairo` (`google_fonts`) | خط موحد واضح للعربية والإنجليزية |

---

## 🏛️ Architecture & Data Flow

يعتمد المشروع على **Repository Pattern + Provider** مع فصل كامل بين واجهات المستخدم (`screens/`) ومصادر البيانات (`data/`):

```mermaid
flowchart LR
    UI["Screens (12 Team + Settings)"] --> Providers["Provider (Auth / Mafqood / Settings)"]
    Providers --> Repo["Abstract Repositories"]
    Repo --> Fake["FakeAuthRepository & FakeMafqoodRepository\n(Instant Offline Testing)"]
    Repo --> FB["FirebaseAuthRepository & FirebaseMafqoodRepository\n(Production Cloud Firestore Streams)"]
    Providers --> Local["SharedPreferences\n(AppSettingsManager & SavedAccountManager)"]
```

### هيكل المجلدات (`lib/`)

```text
lib/
├── main.dart                         # App entry point, Providers & MaterialApp setup
├── core/
│   ├── data/mock_data_provider.dart  # Realistic bilingual mock data for instant testing
│   ├── localization/app_strings.dart # Arabic (RTL) & English (LTR) string helpers
│   ├── models/                       # AppUser, ReportItem, MatchResult, ChatMessage, AppNotification
│   └── theme/                        # app_colors.dart & app_theme.dart (Material 3 + Cairo)
├── data/
│   ├── local/                        # AppSettingsManager & SavedAccountManager
│   └── repositories/                 # auth_repository.dart & mafqood_repository.dart
├── navigation/
│   ├── app_routes.dart               # Centralized named routes
│   ├── app_router.dart               # Route generator connecting all screens
│   └── main_app_shell.dart           # 4-tab Bottom Navigation Shell
├── ui/widgets/                       # AppScreenContainer, AppCard, ReportCard
└── screens/
    ├── auth_mahmoud/                 # Mahmoud Abo El-Nady (4 screens)
    ├── reports_abdelrahman/          # Abdelrahman Mohamed (4 screens)
    ├── smart_yousef/                 # Yousef Mohamed El-Basuony (4 screens)
    └── settings/                     # Shared SettingsScreen
```

---

## 🤖 آلية المطابقة الذكية | Smart Matching Logic

عند إنشاء أي بلاغ جديد عبر `MafqoodRepository.createReport(report)`:
1. يتم البحث في البلاغات المعتمدة من النوع المقابل (`Lost` ↔ `Found`).
2. يتم حساب درجة التطابق بناءً على:
   - **تطابق الفئة (`category`):** وزن أساسي مرتفع.
   - **تطابق اللون (`color`):** تعزيز الدقة البصرية.
   - **تقارب الموقع (`location`):** مطابقة الكلمات المشتركة في المنطقة.
   - **تشابه العنوان/الوصف (`title`):** كلمات مفتاحية مشتركة.
3. إذا تجاوزت النسبة الحد الأدنى، يتم إنشاء `MatchResult` تلقائياً وإرسال `AppNotification` فوري لكلا الطرفين.

---

## 👥 فريق العمل وتوزيع المهام | Team & Branches

| العضو | الدور | البرانش | المسار والشاشات |
| :--- | :--- | :--- | :--- |
| **يوسف محمد البسيوني**<br>*(Yousef Mohamed El-Basuony)* | Team Lead, Architecture & Smart Backend | `Joo` | `lib/screens/smart_yousef/`<br>• `smart_matches_screen.dart`<br>• `safe_chat_screen.dart`<br>• `admin_dashboard_screen.dart`<br>• `notifications_screen.dart` |
| **عبدالرحمن محمد**<br>*(Abdelrahman Mohamed)* | Reports & Search UI + Backend Co-developer | `Tana7` | `lib/screens/reports_abdelrahman/`<br>• `home_feed_screen.dart`<br>• `report_item_screen.dart`<br>• `item_details_screen.dart`<br>• `search_filter_screen.dart` |
| **محمود أبو النادي**<br>*(Mahmoud Abo El-Nady)* | Auth & Profile UI | `AboElnady` | `lib/screens/auth_mahmoud/`<br>• `splash_screen.dart`<br>• `login_screen.dart`<br>• `register_screen.dart`<br>• `my_profile_screen.dart` |

> **الشاشة المشتركة:** `lib/screens/settings/settings_screen.dart` — إدارة الإشعارات، الثيم، اللغة، التبديل السريع بين الحسابات المحفوظة، وقسم About الفريق.

---

## 🚀 التشغيل السريع | Getting Started

```bash
# 1. Install dependencies
flutter pub get

# 2. Verify static analysis (0 issues)
flutter analyze

# 3. Run on emulator or connected device
flutter run

# 4. Build Debug APK
flutter build apk --debug
```

### تفعيل وضع الإنتاج (Firebase)
التطبيق يعمل افتراضياً عبر `FakeAuthRepository` و `FakeMafqoodRepository` لتجربة كل المزايا فوراً بدون إعداد مسبق. للربط بـ Firebase الحقيقي:
1. أضف `google-services.json` داخل `android/app/` (أو نفّذ `flutterfire configure`).
2. استدعِ `await Firebase.initializeApp();` في `lib/main.dart`.
3. بدّل الـ Repositories إلى `FirebaseAuthRepository()` و `FirebaseMafqoodRepository()`.

---

## 🔀 قواعد Git للتيم | Git Workflow

- يعمل كل عضو على **البرانش الخاص به** (`Joo` / `Tana7` / `AboElnady`) وداخل **مجلد الشاشات المخصص له فقط** لمنع التعارضات.
- قبل الدمج في `main`، تأكد من تشغيل `flutter analyze` بدون أي أخطاء أو تحذيرات.
- راجع لوحة المهام التفصيلية في [`AGILE_BOARD.md`](AGILE_BOARD.md).


---

## 📐 المخططات الهندسية للنظام | System Diagrams

> 📄 نسخة التوثيق الجاهزة للطباعة: [`docs/Mafqood_Section1_Documentation.pdf`](docs/Mafqood_Section1_Documentation.pdf)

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
    F. Branch Merge & Firebase Setup    :f1, after e1, 7d
    G. Testing & Final APK Build        :g1, after f1, 7d
```

### 2. المسار الحرج (Critical Path Method — CPM)
```mermaid
flowchart LR
    A["A: Analysis (1W)"] --> B["B: Core Arch (1W)"]
    B --> C["C: Auth UI (2W)"]
    B --> D["D: Reports UI (2W)"]
    B --> E["E: Smart & Chat (2W)"]
    C --> F["F: Integration (1W)"]
    D --> F
    E --> F
    F --> G["G: Testing & APK (1W)"]

    style A fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style B fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style E fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style F fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
    style G fill:#fef2f2,stroke:#dc2626,color:#7f1d1d
```
**المسار الحرج:** `A → B → (C / D / E) → F → G` — **المدة الكلية: 6 أسابيع**

### 3. مخطط السياق (Context Diagram — DFD Level 0)
```mermaid
flowchart LR
    User["User (Owner / Finder)"] -->|Report, Search, Chat| Sys(("0.0 Mafqood System"))
    Sys -->|Matches & Alerts| User
    Admin["Admin (Moderator)"] -->|Approve / Delete| Sys
    Sys -->|Pending Reports| Admin
    Sys -->|Save / Query Data| FB["Firebase (Auth & Firestore)"]
    FB -->|Real-time Streams| Sys
```

### 4. مخطط تدفق البيانات (DFD Level 1)
```mermaid
flowchart TD
    P1(["1.0 Auth & Profile"]) --> D1[("D1: Users")]
    P2(["2.0 Manage Reports"]) --> D2[("D2: Reports")]
    P2 -->|New Report| P3(["3.0 Smart Matching"])
    D2 -->|Opposite Reports| P3
    P3 --> D3[("D3: Matches")]
    P3 -->|Match Alert| P4(["4.0 Chat & Notifications"])
    P4 --> D4[("D4: Chats & Alerts")]
```

### 5. مخطط حالات الاستخدام (Use Case Diagram)
```mermaid
flowchart LR
    User(["User"]) --> UC1(["Login / Setup Profile"])
    User --> UC2(["Report Lost / Found Item"])
    User --> UC3(["Search & Filter Items"])
    User --> UC4(["Safe Chat & Confirm Match"])
    UC2 -.->|Triggers| Engine(["Matching Engine"])
    Admin(["Admin"]) --> UC5(["Approve / Delete Reports"])
```

### 6. مخطط الفئات (Class Diagram — Dart Models)
```mermaid
classDiagram
    class AppUser {
        +String uid
        +String name
        +String email
        +String phone
        +String role
        +bool isAdmin()
    }
    class ReportItem {
        +String id
        +String userId
        +ReportType type
        +ItemCategory category
        +String title
        +String color
        +String location
        +ReportStatus status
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
        string Phone
        string Role
    }
    REPORT {
        string Report_ID PK
        string User_ID FK
        string Type
        string Category
        string Location
        string Color
    }
    MATCH {
        string Match_ID PK
        string Lost_ID FK
        string Found_ID FK
        int Match_Score
    }
    CHAT_MESSAGE {
        string Message_ID PK
        string Chat_ID
        string Sender_ID FK
        string Text
    }
    NOTIFICATION {
        string Notif_ID PK
        string User_ID FK
        string Title
        bool Is_Read
    }
```

### 8. مخطط التسلسل (Sequence Diagram)
```mermaid
sequenceDiagram
    actor User
    participant UI as Flutter UI
    participant Repo as MafqoodRepository
    participant DB as Firestore / MockDB

    User->>UI: Submit Lost/Found Report
    UI->>Repo: createReport(report)
    Repo->>DB: Save Report
    Repo->>DB: Query Opposite Reports
    DB-->>Repo: Matching Candidates
    Repo-->>UI: MatchResult + AppNotification
    UI-->>User: Show Match & Alert
```

### 9. مخطط النشاط (Activity Diagram)
```mermaid
flowchart TD
    Start(("Start")) --> Login["User Logs In"]
    Login --> Select["Select Lost or Found"]
    Select --> Fill["Fill Details & Upload Image"]
    Fill --> Save["Save Report to Database"]
    Save --> Check{"Match Score >= 60%?"}
    Check -->|Yes| Notify["Send Notification & Open Safe Chat"]
    Check -->|No| End(("End"))
    Notify --> End
```

### 10. الترخيص (License)
هذا المشروع مرخّص تحت رخصة **MIT License** — راجع ملف [LICENSE](LICENSE) لمزيد من التفاصيل.

