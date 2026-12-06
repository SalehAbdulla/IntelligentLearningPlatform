# Sprint 1 viva: the script

**Session: Sunday 6 Dec. You need the app running on your own device, and you must be able to point at code.**
This sheet is ordered exactly as the session should go. Practise it twice out loud, then once with the timer.

---

## 0. Before you leave (30 minutes, do not skip)

```bash
cd /Users/salehabdulla/Desktop/coding/IntelligentLearningPlatform
bash tools/run-ios.sh                      # signed build; NEVER enter the session straight after `xcodebuild test`
node tools/check-deployed-rules.js         # expect: deployed rules match the repo
node backend/scripts/check-indexes.mjs     # expect: 10/10 queries answered
```

Then on the simulator, confirm **in this order**:

| Check | What you should see |
|---|---|
| Home | a name, no red offline banner, tab bar present |
| Key icon (top right) | "Switch account" sheet with four roles |
| Library | the **Unix** PDF and **Hello World** text material |

**If the app opens on the profile wizard instead of Home**, the signed-in account has an incomplete profile.
Tap the key icon and choose **Sara Ali** (`student@studyforge.test`, password `changeme`) — that is the account
holding the sprint's data. If there is no key icon, the session is gone: reinstall with
`xcrun simctl uninstall booted com.studyforge.app && bash tools/run-ios.sh` and sign in as that account.

If the summary shows an error, check `bash tools/run-ios.sh` was the last thing you ran. The AI retries a 503
twice, so a single failure is usually a spike rather than a bug.

**Have these four files open in your editor, in this order** (`code -g <file>` jumps to a line):

```bash
code -g ios/StudyForge/StudyForge/Core/Materials/MaterialFirestoreMapper.swift:70
code -g ios/StudyForge/StudyForge/Core/Flashcards/FirestoreDeckStore.swift:96
code -g ios/StudyForge/StudyForge/Core/Quizzes/FirestoreQuizStore.swift:97
code -g ios/StudyForge/StudyForge/Core/AI/GeminiCloudProvider.swift:248
```

---

## 1. Opening (30 seconds)

> "My lane is M1: F01 authentication, F02 the material library, and F14 notifications. This sprint I did two
> things: **a file can now leave the device**, and **the database survives a reinstall** — eight collections
> moved to Firestore without changing a single screen. Then I found **eight defects** that the unit tests could
> not catch, because they only appear against the deployed system."

Then stop talking and show. One sentence, then the device.

### The strongest opening you have, and it costs nothing

Do this **before** they arrive, and it becomes the first thing you say:

> ```bash
> xcrun simctl uninstall booted com.studyforge.app && bash tools/run-ios.sh
> ```

That erases the app entirely. Sign in as `student@studyforge.test`, and the **library is already populated**
— the Unix PDF and the Hello World material are in Firestore, not on the device. Then:

> "I just erased the app. Nothing is on this device. My library came back, because the data layer I built this
> sprint is not a JSON file any more. That is the whole sprint in one screen."

---

## 2. Live demo (4 minutes, in this order)

| # | Do this | Say this |
|---|---|---|
| 1 | Home screen | "Signed in against the real project. No offline banner: it now needs a failed HEAD, not just an unhappy network monitor." |
| 2 | Library → tap **Unix** | "This PDF came through my import screen. It is also in Cloudinary — I'll show the proof in a moment." |
| 3 | Summaries → Unix → Short · Bullet points → **Generate** | "Cloud tier, `gemini-3.5-flash-lite`. It retries a 503 twice before reporting." |
| 4 | When the summary appears | "Grounded: the TL;DR, key points and glossary, with the citation back to the material." |
| 5 | Study → flashcards → save a deck | "This is the write that was broken this morning: deck and cards in one batch → denied. It now writes the parent first." |
| 6 | Key icon → **Switch account** | "Four seeded roles; admin and tutor are no longer sent into the student wizard." |


---

## 3. Code tour (4 minutes, four stops)

Each stop is **one file, one line, one sentence**. Point at the line; do not read the file.

### Stop 1 — the mapper/store seam · `MaterialFirestoreMapper.swift:70`

> "Every collection has a **pure mapper** that turns a document into a domain value, and a store actor behind
> the protocol that already existed. The mapper imports no Firebase, so it is testable without a project. Line
> 70 is the only real decision in it: text is inlined up to 700 KB, and above that it is **flagged, not
> truncated** — truncating would ground the AI in half a lecture without saying so."

If asked "why 700 KB": Firestore caps a document at 1 MiB; 700 KB leaves room for every other field, and a
typical extraction is about 40 KB.

### Stop 2 — the batch defect · `FirestoreDeckStore.swift:96`

> "A card is authorised through its deck: the rule calls `get(decks/{id})`. Inside a `WriteBatch`, a rule's
> `get()` sees the state **before** the batch — so writing a deck and its cards together is judged against a
> deck that does not exist yet, the expression throws, and the whole batch is denied. Zero documents were
> written. The fix is at line 96: write the parent, commit, then the children. The same shape was in five
> stores."

This is the stop that earns marks. It shows you understand a rule/transaction interaction that no unit test
can see.

### Stop 3 — append-only attempts · `FirestoreQuizStore.swift:97`

> "The rules make a quiz attempt immutable — `allow update, delete: if false` — because the mastery derived
> from it is computed server-side, so a client must not be able to edit its own history. So line 97 reads the
> existing attempt ids, and line 124 only **creates** the ones that are new. Rewriting an existing attempt is
> denied, and a naive `setData` would have failed the whole batch the second time a student opened a
> scorecard."

### Stop 4 — the AI resilience · `GeminiCloudProvider.swift:248`

> "Line 248 is the list of statuses I retry: 408, 429 and the 5xx family. I added it after a 503 killed the
> demo path while the same request answered 200 seconds later. Line 303 is the 404 case: a retired model now
> names itself instead of showing 'something went wrong', which is what cost me an afternoon."

---

## 4. The eight defects in sixty seconds

Do not narrate all eight. Say the shape, then give three examples and offer the rest.

> "Eight defects, all found by running the app, none catchable by 1057 unit tests — because in each case the
> repository was right and the deployment was not. Three of them: the **deployed rules were two months stale**,
> so a profile save was denied by rules that the repo allowed; the **indexes were declared but never deployed**,
> so queries failed while the file looked correct; and Google **retired the model** the app was pinned to,
> which surfaced as a generic error."

Then, if they want detail: they are listed in the PDF, page 4, one row each, with the log line as evidence.

---

## 5. Questions you will be asked

| Question | Answer |
|---|---|
| Why Firestore and not Realtime Database? | Per-document security rules and queries I can reason about; adding a product also means editing the `.xcodeproj`, which the lane guard forbids. |
| Then what is your "realtime"? | `addSnapshotListener`, granted per screen — live quiz, chat, folder activity. Not a second database. |
| How do you know the database works? | `backend/scripts/verify-writes.mjs` reads it with Admin credentials and prints what is stored. It caught that the PDF had really uploaded. |
| How do you know the rules are deployed? | `node tools/check-deployed-rules.js` compares the live ruleset to the file; it compares bytes and timestamps. |
| What happens if the upload fails? | Nothing blocks the import: the file stays local, no `storagePath` is written, and the screen does not claim it is in the cloud. |
| Does the cloud copy open? | **No, not yet** — delivery returns 401 because the account blocks PDF/ZIP delivery. Upload and download are separate permissions; the fix is one Security setting, or signed URLs. |
| What did you get wrong? | Deploying rules but not indexes, and trusting a friendly error message over the log. Both are now tools, not habits. |
| What is not done? | Six of eight collections have not been seen live; the cloud badge; `progress` needs a read-only repository because the rules forbid client writes; the realtime stream. |

---

## 6. If something breaks

| Symptom | Cause | Do this |
|---|---|---|
| "You're offline" banner while Wi-Fi is up | The **Simulator's** network path has stuck `unsatisfied` | Reboot the device: `xcrun simctl shutdown booted && xcrun simctl boot booted`, then relaunch. The app now also clears the banner by itself within ~10 s |
| Sign-in fails, `-34018` in the log | A test run left an **unsigned** app | `bash tools/run-ios.sh`, wait for "bundle is signed" |
| Firestore screens empty or an error | Indexes still building, or offline | `node backend/scripts/check-indexes.mjs`; say "the index is building, which takes minutes" |
| AI shows "busy, try again" | Provider spike | Tap once more; say the retry is deliberate |
| Nothing at all works | Simulator state | Fall back to the PDF figures and the evidence files — they are the same evidence |

**Do not** debug live for more than 60 seconds. Say "that is a known failure mode, here is the tool that
catches it", show the tool, and move on. That reads as control; fiddling reads as luck.

---

## 7. Close (20 seconds)

> "Eight collections in Firestore behind unchanged protocols, cloud upload proved against the live account, and
> eight defects that only a deployed system could show. Next: the six unseen collections, the cloud badge, and
> the realtime stream for the live quiz."

Do **not** demo what you cannot finish. If the AI is slow, keep talking about the retry, don't tap again.
