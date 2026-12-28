import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const PROJECT_ID = 'shopease-763ca';
const COLLECTION = 'pickupPoints';

const points = [
  {
    id: 'clock-tower',
    name: 'Clock Tower',
    address: 'Kutchery Bazaar, Faisalabad',
    lat: 31.4187,
    lng: 73.0791,
  },
  {
    id: 'd-ground',
    name: 'D Ground',
    address: 'Peoples Colony, Faisalabad',
    lat: 31.4155,
    lng: 73.1013,
  },
  {
    id: 'susan-road',
    name: 'Susan Road',
    address: 'Madina Town, Faisalabad',
    lat: 31.4395,
    lng: 73.1067,
  },
];

const normalize = (value) =>
  typeof value === 'string' ? value.trim().toLowerCase().replace(/\s+/g, ' ') : '';

export function planSeed(existingDocs) {
  const create = [];
  const skipped = [];
  for (const { id, ...data } of points) {
    // Recognize previously added Auto-ID documents by their name.
    const matches = existingDocs.filter(
      (doc) => normalize(doc.data.name) === normalize(data.name),
    );
    if (matches.length) {
      const needsReview = matches.length > 1 || matches.some(
        (doc) =>
          normalize(doc.data.address) !== normalize(data.address) ||
          doc.data.lat !== data.lat ||
          doc.data.lng !== data.lng,
      );
      skipped.push({ name: data.name, ids: matches.map((doc) => doc.id), needsReview });
      continue;
    }

    // Never replace an unrelated document that happens to use the same ID.
    if (existingDocs.some((doc) => doc.id === id)) {
      throw new Error(`Existing document "${id}" has a different name. No changes made; review it in Firestore.`);
    }
    create.push({ id, data });
  }
  return { create, skipped };
}

function verifyProject() {
  const config = JSON.parse(
    readFileSync(new URL('../android/app/google-services.json', import.meta.url), 'utf8'),
  );
  if (config.project_info?.project_id !== PROJECT_ID) {
    throw new Error(`Expected Firebase project "${PROJECT_ID}" in android/app/google-services.json. Check that you opened the correct ShopEase project.`);
  }
  if (process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error('FIRESTORE_EMULATOR_HOST is set. Unset it to seed your real Firebase project.');
  }
}

function report(plan, applied) {
  for (const entry of plan.create) {
    console.log(`${applied ? 'CREATED' : 'WOULD CREATE'}: ${entry.data.name}`);
  }
  for (const entry of plan.skipped) {
    console.log(`SKIPPED: ${entry.name} (already exists: ${entry.ids.join(', ')})`);
    if (entry.needsReview) {
      console.warn('  Existing data differs from the assignment or has duplicates. Review it manually; it was not edited.');
    }
  }
  console.log(`\n${applied ? 'Created' : 'Would create'}: ${plan.create.length}; skipped: ${plan.skipped.length}`);
}

async function main() {
  const args = process.argv.slice(2);
  if (args.length > 1 || (args.length === 1 && !['--apply', '--dry-run'].includes(args[0]))) {
    throw new Error('Usage: node scripts/seed_pickup_points.js [--dry-run | --apply]');
  }
  const apply = args[0] === '--apply';
  verifyProject();

  const { initializeApp, applicationDefault, deleteApp } = await import('firebase-admin/app');
  const { getFirestore } = await import('firebase-admin/firestore');
  const app = initializeApp({ projectId: PROJECT_ID, credential: applicationDefault() });

  try {
    const collection = getFirestore(app).collection(COLLECTION);
    console.log(`Firebase project: ${PROJECT_ID}\nCollection: ${COLLECTION}\nMode: ${apply ? 'APPLY' : 'PREVIEW (no writes)'}\n`);
    let plan;
    if (apply) {
      // Read, check for duplicates, and create missing points atomically.
      // create() fails instead of overwriting an existing document.
      plan = await getFirestore(app).runTransaction(async (transaction) => {
        const snapshot = await transaction.get(collection);
        const result = planSeed(snapshot.docs.map((doc) => ({ id: doc.id, data: doc.data() })));
        for (const { id, data } of result.create) {
          transaction.create(collection.doc(id), data);
        }
        return result;
      });
    } else {
      const snapshot = await collection.get();
      plan = planSeed(snapshot.docs.map((doc) => ({ id: doc.id, data: doc.data() })));
    }
    report(plan, apply);
    if (!apply) console.log('To save: node scripts/seed_pickup_points.js --apply');
    else console.log('Done. Open Firebase Console > Firestore Database > pickupPoints.');
  } finally {
    await deleteApp(app);
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((error) => {
    console.error('Seed failed:', error.message);
    console.error('Check Google Cloud authentication, project ID, internet, and Firestore permissions.');
    process.exitCode = 1;
  });
}
