import { initializeApp, cert } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const keyPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ??
  `${process.env.HOME}/.studyforge/serviceAccountKey.json`;
initializeApp({ credential: cert(keyPath) });
const db = getFirestore();

const decks = await db.collection('decks').get();
console.log('decks:', decks.size);
for (const doc of decks.docs) {
  const d = doc.data();
  const cards = await doc.ref.collection('cards').get();
  console.log('---');
  console.log('  id        :', doc.id);
  console.log('  hasOwner  :', 'ownerUid' in d, d.ownerUid ?? '(missing)');
  console.log('  title     :', d.title ?? '(missing)');
  console.log('  cards     :', cards.size);
}
