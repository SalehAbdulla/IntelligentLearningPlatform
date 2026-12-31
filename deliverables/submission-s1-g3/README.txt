S1-G3 - StudyForge - Submission README
=======================================

App name
--------
StudyForge (Intelligent Learning Platform)

GitHub link for the app (public repository)
--------------------------------------------
https://github.com/SalehAbdulla/IntelligentLearningPlatform

Group members (name and ID)
---------------------------
- Saleh Abdulla       202300540
- Mohammed Almadhoon  202401702
- Tasbeeh Saeed      202305409
- Shahad Ashoor      202305767
- Fatema Ghareeb     202304804

Libraries, packages and external code referenced
-------------------------------------------------
Swift Package Manager: Firebase iOS SDK (github.com/firebase/firebase-ios-sdk)
  linked products: FirebaseAuth, FirebaseFirestore, FirebaseFunctions, FirebaseCore
Google Gemini Developer API (REST call over URLSession — no SDK; used for tier-1 cloud AI)
Cloudinary (image/media upload endpoint — optional; REST over URLSession, no SDK)
Apple system frameworks: SwiftUI, Foundation, FoundationModels (on-device AI),
  Charts, PDFKit, Vision, StoreKit, UserNotifications, AuthenticationServices,
  PhotosUI, MessageUI, CryptoKit, Network, Observation, Synchronization, UIKit
Swift Testing (test target)
Node.js + firebase-tools (backend folder: Firestore rules, Functions, seed scripts)
No third-party UI libraries; no other external code.

Steps to set up the project, including any backend configuration (if necessary)
--------------------------------------------------------------------------------
1. Requirements: macOS with Xcode 26+ (verified on Xcode 27.0), iOS 26+ simulator.
2. Open the Xcode project:
   ios/StudyForge/StudyForge.xcodeproj
3. Build & run the scheme "StudyForge" on an iPhone simulator (see simulators below).
   - With NO GoogleService-Info.plist (the default in this zip), Debug builds talk to the
     LOCAL Firebase emulator that ships in backend/. Start it:
       cd backend
       npm install
       npm run emulators
     (Auth 9099, Firestore 8080, Storage 9199, Emulator UI http://127.0.0.1:4000)
   - The emulator starts with NO accounts (its data is in memory). To get the six demo
     accounts in the emulator, either sign up for each address from the app, or create them
     against the Auth emulator's REST API (accounts:signUp) and set the custom claims
     role/plan - the same claims the seeder writes for the real project.
4. In-app demo content (SEEDED DATA, no server needed):
   - DEBUG build: the Developer card (Profile -> Development) has one-tap demo profiles
     (Empty / Starter / Busy / Edge). "Busy" seeds a full profile through the app's own
     stores: materials, a study plan, decks, quizzes, summaries, bookmark collections,
     shared folders, groups + chat, coach threads, notifications. "Clear demo data"
     removes exactly the demo_-prefixed items.
   - Launch arguments: -seedDemo (signed-in student with the seeded library) and
     -seedRole student|tutor|admin; -seedLibrary.
5. Backend demo content for a REAL Firebase project (optional; needs a service-account key):
     cd backend
     npm run seed:accounts -- --key /path/to/serviceAccountKey.json   # 6 demo accounts
     npm run seed:content  -- --key /path/to/serviceAccountKey.json   # full seeded content
     npm run seed:content  -- --key ... --clear                        # remove it again
   The backend folder in this zip also holds firestore.rules, firebase.json and functions/.
6. Optional — real cloud AI (Gemini):
   - Put GEMINI_API_KEY in a .env.local file at the repo root, OR launch the app through
     tools/run-ios.sh (it passes the key to the simulator via SIMCTL_CHILD_GEMINI_API_KEY).
   - Without a key, on-device AI is unavailable in the Simulator and AI screens show
     "On-device AI isn't available" (expected — use the cloud model instead).
7. Optional — real Firebase project: add ios/StudyForge/StudyForge/GoogleService-Info.plist
   (not included, gitignored, project studyforge-it8108).
8. Tests: in Xcode, Product > Test (or `xcodebuild ... -scheme StudyForge test`).

Simulators used for testing the application
--------------------------------------------
- iPhone 17 (iOS 27.0) — primary, used for all local testing
- iPhone 18 Pro Max (iOS 27.0) — used for the on-device model spike

Test accounts and login credentials, including the admin account
------------------------------------------------------------------
All passwords: changeme
- Admin        admin@studyforge.test      (role: admin / plan: pro)
- Student 1    student@studyforge.test    (role: student / plan: free)  — golden path
- Student 2    student2@studyforge.test   (role: student / plan: pro)
- Student 3    student3@studyforge.test   (role: student / plan: pro)
- Group member group@studyforge.test      (role: student / plan: plus)
- Tutor        tutor@studyforge.test      (role: tutor / plan: pro)
