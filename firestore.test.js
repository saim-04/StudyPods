const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const { test, before, after, beforeEach } = require("node:test");
const fs = require("node:fs");

let testEnv;
const PROJECT_ID = process.env.GCP_PROJECT || "demo-no-project";
const ALICE_UID = "alice_123";
const BOB_UID = "bob_456";

const [emulatorHost, emulatorPortStr] = (
  process.env.FIRESTORE_EMULATOR_HOST || "127.0.0.1:8085"
).split(":");
const emulatorPort = parseInt(emulatorPortStr, 10);

function validUserPayload(uid, email, name) {
  const now = new Date(Date.now() - 1000);
  return {
    uid,
    name,
    email,
    examName: "Final Exams",
    examDate: "2026-12-19",
    createdAt: now,
    updatedAt: now,
  };
}

function validPodPayload(ownerUid, ownerEmail, extra = {}) {
  const now = new Date(Date.now() - 1000);
  return {
    ownerId: ownerUid,
    memberUids: [ownerUid],
    isPublic: true,
    name: "CSE 301 Warriors",
    course: "Database Systems",
    tags: ["Midterm Prep"],
    members: [ownerEmail],
    maxMembers: 5,
    streak: 0,
    lastCheckIn: "",
    sessions: [],
    resources: [],
    createdAt: now,
    updatedAt: now,
    ...extra,
  };
}

before(async () => {
  const rules = fs.readFileSync("./firestore.rules", "utf8");
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules,
      host: emulatorHost,
      port: emulatorPort,
    },
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

beforeEach(async () => {
  if (testEnv) {
    await testEnv.clearFirestore();
  }
});

test("Unauthenticated user cannot read or write users or pods", async () => {
  const unauthDb = testEnv.unauthenticatedContext().firestore();
  await assertFails(unauthDb.collection("users").doc(ALICE_UID).get());
  await assertFails(
    unauthDb.collection("users").doc(ALICE_UID).set(validUserPayload(ALICE_UID, "alice@uni.edu", "Alice"))
  );
  await assertFails(unauthDb.collection("pods").where("isPublic", "==", true).get());
  await assertFails(
    unauthDb.collection("pods").doc("pod_1").set(validPodPayload(ALICE_UID, "alice@uni.edu"))
  );
});

test("User profile owner isolation and exam countdown update", async () => {
  const aliceDb = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bobDb = testEnv.authenticatedContext(BOB_UID).firestore();

  await assertSucceeds(
    aliceDb.collection("users").doc(ALICE_UID).set(validUserPayload(ALICE_UID, "alice@uni.edu", "Alice"))
  );

  // Owner can read and update exam settings
  await assertSucceeds(aliceDb.collection("users").doc(ALICE_UID).get());
  await assertSucceeds(
    aliceDb.collection("users").doc(ALICE_UID).update({
      examName: "OS Midterm",
      examDate: "2026-12-25",
      updatedAt: new Date(Date.now() - 500),
    })
  );

  // Owner cannot mutate immutable createdAt or inject ghost field
  await assertFails(
    aliceDb.collection("users").doc(ALICE_UID).update({
      createdAt: new Date(Date.now() - 200),
      updatedAt: new Date(Date.now() - 200),
    })
  );
  await assertFails(
    aliceDb.collection("users").doc(ALICE_UID).update({
      isAdmin: true,
      updatedAt: new Date(Date.now() - 200),
    })
  );

  // Bob cannot read or modify Alice's profile (PII isolation)
  await assertFails(bobDb.collection("users").doc(ALICE_UID).get());
  await assertFails(
    bobDb.collection("users").doc(ALICE_UID).update({
      name: "Hijacked",
      updatedAt: new Date(Date.now() - 200),
    })
  );
});

test("Pod creation, filtered queries, join/leave, and member-only updates", async () => {
  const aliceDb = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bobDb = testEnv.authenticatedContext(BOB_UID).firestore();

  // Alice creates a public pod
  await assertSucceeds(
    aliceDb.collection("pods").doc("pod_1").set(validPodPayload(ALICE_UID, "alice@uni.edu"))
  );

  // Filtered queries matching security rules succeed
  await assertSucceeds(aliceDb.collection("pods").where("isPublic", "==", true).get());
  await assertSucceeds(
    aliceDb.collection("pods").where("memberUids", "array-contains", ALICE_UID).get()
  );

  // Unfiltered list query on top-level pods fails
  await assertFails(aliceDb.collection("pods").get());

  // Non-member Bob cannot add session or check in before joining
  await assertFails(
    bobDb.collection("pods").doc("pod_1").update({
      streak: 1,
      lastCheckIn: "2026-12-01",
      updatedAt: new Date(Date.now() - 500),
    })
  );

  // Bob can join the pod and initialize his own streak starting at 1
  await assertSucceeds(
    bobDb.collection("pods").doc("pod_1").update({
      memberUids: [ALICE_UID, BOB_UID],
      members: ["alice@uni.edu", "bob@uni.edu"],
      [`memberStreaks.${BOB_UID}`]: 1,
      [`memberCheckIns.${BOB_UID}`]: "",
      updatedAt: new Date(Date.now() - 400),
    })
  );

  // Now Bob (as a member) can check in and add sessions/resources
  await assertSucceeds(
    bobDb.collection("pods").doc("pod_1").update({
      streak: 1,
      lastCheckIn: "2026-12-01",
      [`memberStreaks.${BOB_UID}`]: 2,
      [`memberCheckIns.${BOB_UID}`]: "2026-12-01",
      sessions: [{ title: "ER Diagrams", time: "2026-12-02T18:00:00.000Z" }],
      resources: [
        {
          title: "Cheatsheet",
          type: "note",
          content: "Primary keys must be unique",
          sharedBy: "bob@uni.edu",
        },
      ],
      updatedAt: new Date(Date.now() - 300),
    })
  );

  // Bob cannot delete Alice's pod while Alice is still a member
  await assertFails(bobDb.collection("pods").doc("pod_1").delete());

  // Bob can leave the pod
  await assertSucceeds(
    bobDb.collection("pods").doc("pod_1").update({
      memberUids: [ALICE_UID],
      members: ["alice@uni.edu"],
      updatedAt: new Date(Date.now() - 200),
    })
  );

  // Alice (last member) can leave without deleting; pod remains public with 0 members
  await assertSucceeds(
    aliceDb.collection("pods").doc("pod_1").update({
      memberUids: [],
      members: [],
      updatedAt: new Date(Date.now() - 150),
    })
  );

  // Alice can rejoin and Bob can discover/join the 0-member pod
  await assertSucceeds(
    aliceDb.collection("pods").doc("pod_1").update({
      memberUids: [ALICE_UID],
      members: ["alice@uni.edu"],
      updatedAt: new Date(Date.now() - 100),
    })
  );

  // Owner Alice can delete the pod
  await assertSucceeds(aliceDb.collection("pods").doc("pod_1").delete());
});

test("Authenticated user can seed a public Discover demo pod and join it", async () => {
  const aliceDb = testEnv.authenticatedContext(ALICE_UID).firestore();
  const bobDb = testEnv.authenticatedContext(BOB_UID).firestore();

  await assertSucceeds(
    aliceDb.collection("pods").doc("discover_pod").set(
      validPodPayload(ALICE_UID, "farhan@university.edu", {
        memberUids: ["demo_farhan"],
        isPublic: true,
        name: "Network Ninjas",
        course: "Computer Networks",
      })
    )
  );

  // Bob can join the Discover pod
  await assertSucceeds(
    bobDb.collection("pods").doc("discover_pod").update({
      memberUids: ["demo_farhan", BOB_UID],
      members: ["farhan@university.edu", "bob@uni.edu"],
      updatedAt: new Date(Date.now() - 100),
    })
  );
});

