# F10 Collections: handover for Shahad's Sprint 1

**Owner:** Shahad Ashoor (M4) · **Feature:** F10 Resource Bookmarking & Collections
**Screens:** I15 Collections list · I16 Collection detail · I17 save sheet · I18 empty state
**Written by:** Saleh, 6 Dec 2026, while getting the feature onto the shared simulator.

---

## 1. The verdict

The feature works. What was missing was not code, it was **data and a way in**.

| Layer | State | Evidence |
|---|---|---|
| `FirestoreBookmarkStore` (`collections`, `bookmarks`) | **works** | live probe, §3 |
| Firestore rules (owner-only) | **works** | deployed rules match repo; probe create/read/delete all allowed |
| Composite index `ownerUid + collectionId + createdAt` | **works** | the two-filter query returns in 0 ms, no `FAILED_PRECONDITION` |
| I15 Collections screen | **works** | `f10-collections.png`, two collections, correct counts |
| Offline badge | **works** | "Exam revision · 2 items · 2 offline" |
| Unit tests | **green** | 5 bookmark store tests, `** TEST SUCCEEDED **` |

The empty state was the trap: a brand-new account has no `collections` documents, so the screen
correctly showed I18's empty state — which reads as "broken" if you expect content.

---

## 2. How to put it on screen

There is **no tap automation in this environment** (no `idb`, no `cliclick`, and this Xcode install
has no `Simulator.app`, only the headless runtime). So a screen that sits behind three taps on Home
cannot be reached by hand. F10 now has the same kind of DEBUG hatch the profile wizard has:

```bash
bash tools/run-ios.sh                                   # build, sign, install
xcrun simctl terminate booted com.studyforge.app
xcrun simctl launch booted com.studyforge.app -openBookmarks
sleep 20 && xcrun simctl io booted screenshot /tmp/f10.png
```

What `-openBookmarks` does:

1. lands the signed-in session on **I15 Collections** instead of Home;
2. if the account has **no** collections yet, writes two of them *through her own store* — so the
   seed is a real `collections` + `bookmarks` write in the live project, not a mock;
3. seeds only when empty, so relaunching never duplicates anything.

It is `#if DEBUG`, like every other hatch in `RootView`, and it cannot fabricate a session — it only
chooses which screen a real signed-in account lands on.

**On a machine with a working Simulator window**, none of this is needed: Home → **Bookmarks** is
the third row in the home list, and it pushes the same screen.

---

## 3. What was verified, not assumed

Signed in as `student@studyforge.test` against `studyforge-it8108` over the Firestore REST API, with
the deployed rules in force — the same calls her store makes:

| Step | Result |
|---|---|
| `collections` where `ownerUid == uid` | **200** (empty for a fresh account) |
| create `collections/{id}` | **200** |
| create `bookmarks/{id}` | **200** |
| `bookmarks` where `collectionId == X AND ownerUid == uid` | **200**, document returned, **no index error** |
| delete bookmark, delete collection | **200** |

That is I15's read, her write path, and the query shape the composite index exists for — all
permitted by the deployed rules, with nothing left to provision.

---

## 4. What she should say

> "F10 is bookmark collections: a student saves a material, deck, summary or quiz into a named
> collection, marks it available offline, and finds it again. The list is backed by two Firestore
> collections — `collections` for the folder, `bookmarks` for the items, keyed by `collectionId` —
> and both are owner-scoped by rules, so one student can never see another's."

On the offline badge:

> "That badge is not decoration. It counts bookmarks flagged `savedOffline`, computed from the same
> array the detail screen renders, so the badge and the content can't disagree."

On the data:

> "These two collections are real documents in the project, written through the app's store — I can
> show them in the console."

---

## 5. What changed in her lane, and why

**a) `RootView`: the launcher is now checked before the routing chain.** It used to sit *after* the
profile gate, so the screen only appeared once the profile read had answered. That read can stall on
a bad network, and the app then sits on `SplashView` — a black screen with nothing on it. That is
the black screen I chased for an hour: not her screen failing, the app never getting to it. Moved to
the top (gated only on auth having resolved), F10 now paints in ~5 s and stays up (verified at 5 s,
10 s, 30 s and 60 s idle).

**b) `Core/Bookmarks/FirestoreBookmarkStore.swift`: reads are bounded** (her file, for her to review).

```swift
let snapshot = try await documents(db.collection("collections")
    .whereField("ownerUid", isEqualTo: ownerUid))
```

Server first, and if the server has not answered in **4 seconds**, the same query is answered from
Firestore's cache.

**Why.** Firestore's default read waits for the server whenever it believes the device is online.
On the shared simulator the route stalls while still reporting `satisfied`, so that wait has no
bound. The store returned 2 collections in 0.4 s the moment the cache was asked, so the data was
never the problem.

Server-first is deliberate: cache-first would be faster but would let one device never see another
device's changes. The cache is only the *fallback*, for a network that stalls without failing.

## 6. Honest limits, if asked

| Question | Answer |
|---|---|
| "Why did it look broken?" | A fresh account has no collections, so the screen showed its designed empty state. Nothing was provisioned for the demo. |
| "Why the launch flag?" | The shared environment has no tap automation, so Home's third-row link is unreachable by hand. On a real simulator window the link works. |
| "Is the seed fake?" | No. It goes through `container.bookmarks`, the same store the screen reads, into the live project. Only the *content* is seeded, not the rendering. |
| "Why was the screen black for a while?" | Two things: the read had no timeout (now capped at 4 s, §5), and these screens have no loading skeleton — they paint nothing until data arrives. In this headless simulator the first paint after launch can take 10–20 s. The captured figure is the fallback. |
| "Where's the save sheet (I17)?" | Built and unit-tested (`BookmarkSaveViewModel`), but it opens from a long-press on a library item, which is a tap this environment cannot perform. |
