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
No third-party UI libraries; no other external code.

Steps to set up the project, including any backend configuration (if necessary)
--------------------------------------------------------------------------------
1. Requirements: macOS with Xcode 26+ (verified on Xcode 27.0), iOS 26+ simulator.
2. Open the Xcode project:
   ios/StudyForge/StudyForge.xcodeproj
3. Build & run the scheme "StudyForge" on an iPhone simulator (see simulators below).
   - With NO GoogleService-Info.plist (the default in this zip), Debug builds talk to the
     LOCAL Firebase emulator. Start it from the backend folder of the GitHub repo:
       cd backend
       npm install
       npm run emulators
     (Auth 9099, Firestore 8080, Storage 9199, Emulator UI http://127.0.0.1:4000)
   - Seeded demo accounts are needed for login: see "Test accounts".
4. Optional — real cloud AI (Gemini):
   - Put GEMINI_API_KEY in a .env.local file at the repo root, OR launch the app through
     tools/run-ios.sh (it passes the key to the simulator via SIMCTL_CHILD_GEMINI_API_KEY).
   - Without a key, on-device AI is unavailable in the Simulator and AI screens show
     "On-device AI isn't available" (expected — use the cloud model instead).
5. Optional — real Firebase project:
   - Add ios/StudyForge/StudyForge/GoogleService-Info.plist (not included, gitignored).
   - Backend (in the GitHub repo, not in this zip) has firestore.rules, firebase.json,
     functions and a seeder:
       cd backend && npm run seed:accounts -- --key /path/to/serviceAccountKey.json
     creates the demo accounts with their role/plan claims on the live project.
6. Tests: in Xcode, Product > Test (or `xcodebuild ... -scheme StudyForge test`).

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
