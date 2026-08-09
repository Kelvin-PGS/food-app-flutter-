# Healthy Food App - Mobile

A premium Flutter mobile application for nutrition tracking and dual-AI health coaching.

## Features
- **Local Qwen AI Coach**: Privacy-focused, offline-capable health advice using the Qwen 1.5B model.
- **ChatGPT Integration**: Optional cloud-based AI support for advanced queries.
- **Food Tracking**: Daily log for calories and macros (Protein, Carbs, Fat).
- **Food Management**: CRUD operations for a custom food database.
- **Premium UI**: Modern dashboard with gradients, smooth animations, and a central notched navigation.

---

## 1. Requirement Tools
Before you begin, ensure you have the following installed:
- **Flutter SDK** (v3.0.0 or higher) - [Installation Guide](https://docs.flutter.dev/get-started/install)
- **Java Development Kit (JDK)** (v11 or higher)
- **Android Studio** or **VS Code** (with Flutter & Dart extensions)
- **Firebase CLI** - Required for backend configuration.
- **Node.js** - Required to run the Firebase CLI.

---

## 2. Installation
1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd mobile
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

---

## 3. How to Run
To run the app on an emulator, physical device, or Windows desktop:
```bash
flutter run
```
*Note: Local AI features are supported on Android, iOS, and Windows. Web (Chrome/Edge) is supported for UI testing but local AI will be disabled.*

---

## 4. Setting up Firebase (Mandatory)
This project requires a Firebase project for authentication and data storage.

1. **Create a Firebase Project** in the [Firebase Console](https://console.firebase.google.com/).
2. **Enable Services**:
   - **Authentication**: Enable "Email/Password".
   - **Firestore Database**: Create a database in "Production mode".
3. **Configure FlutterFire**:
   - Install CLI: `dart pub global activate flutterfire_cli`
   - Run: `flutterfire configure`
   - This will automatically update `lib/firebase_options.dart`.

---

## 5. Setting up the Local AI (Qwen)
The app uses a 1.5B Qwen Instruct model for offline coaching.

### Option A: Automatic Download
1. Navigate to the **Coach** tab.
2. Click **Download Model** (approx. 3GB).

### Option B: Manual Push (Recommended for Developers)
If you already have the `Qwen2.5-1.5B-Instruct-Q4_K_M.gguf` file on your PC, you can push it directly to save time.

#### 1. Push to Temporary Storage
**Bash (Git Bash):**
*Note: We use `//` at the start of the path to prevent Git Bash from incorrectly converting it to a Windows path.*
```bash
"$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" push "lib/data/models/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf" //data/local/tmp/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf
```
**PowerShell:**
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" push "lib\data\models\Qwen2.5-1.5B-Instruct-Q4_K_M.gguf" /data/local/tmp/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf
```
**CMD:**
```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" push "lib\data\models\Qwen2.5-1.5B-Instruct-Q4_K_M.gguf" /data/local/tmp/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf
```

#### 2. Move to App Internal Storage
Run this command in any shell (Replace `com.user.foodapp.mobile` with your package name if different):
```bash
"$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" shell "run-as com.user.foodapp.mobile cp /data/local/tmp/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf /data/data/com.user.foodapp.mobile/app_flutter/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf"
```

#### 3. Cleanup
```bash
"$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe" shell "rm /data/local/tmp/Qwen2.5-1.5B-Instruct-Q4_K_M.gguf"
```

---

## 6. Setting up ChatGPT (Optional)
To enable the secondary ChatGPT feature:
1. Obtain an API Key from [OpenAI Platform](https://platform.openai.com/).
2. Open `lib/providers/chat_gpt_provider.dart`.
3. Paste your key into the `_apiKey` variable.

---

## 7. Maintenance & Seeding
Navigate to the **Profile** screen to access these administrative tools:
- **Seed Database**: Populates your Firestore with an initial catalog of healthy foods.
- **Sync Search Index**: Migrates old data to be compatible with case-insensitive searching.
- **Clear AI Model**: Deletes the local Qwen model file (1.1GB) to free up device storage.
