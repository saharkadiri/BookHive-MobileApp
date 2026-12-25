// Runs the send-push function with simulated Supabase and Firebase servers.
// node supabase/tests/send_push_test.mjs
import assert from "node:assert/strict";
import { generateKeyPairSync } from "node:crypto";
import { test } from "node:test";

const { privateKey } = generateKeyPairSync("rsa", { modulusLength: 2048 });
const base = {
  PUSH_WEBHOOK_SECRET: "hook",
  SUPABASE_URL: "https://db.test",
  FIREBASE_SERVICE_ACCOUNT: JSON.stringify({
    client_email: "push@test",
    project_id: "firebase-test",
    private_key: privateKey.export({ type: "pkcs8", format: "pem" }),
  }),
};
const secretKeys = JSON.stringify({ other: "sb_secret_other", default: "sb_secret_default" });

let env = {};
let calls = [];
let handler;
globalThis.Deno = { env: { get: (name) => env[name] }, serve: (run) => handler = run };
globalThis.fetch = async (url, options = {}) => {
  const call = { url: String(url), method: options.method ?? "GET", headers: new Headers(options.headers), body: options.body };
  calls.push(call);
  if (call.url.startsWith("https://oauth2.googleapis.com/")) {
    return Response.json({ access_token: "google", expires_in: 3600 });
  }
  if (call.url.startsWith("https://fcm.googleapis.com/")) {
    return JSON.parse(call.body).message.fid === "gone"
      ? new Response("UNREGISTERED", { status: 404 })
      : Response.json({});
  }
  assert.ok(call.url.startsWith("https://db.test/rest/v1/user_fcm_tokens"), call.url);
  return call.method === "DELETE"
    ? new Response(null, { status: 204 })
    : Response.json([{ token: "phone" }, { token: "gone" }]);
};
await import("../functions/send-push/index.ts");

const send = (settings, secret = "hook") => {
  env = { ...base, ...settings };
  calls = [];
  return handler(new Request("https://push.test", {
    method: "POST",
    headers: { "x-webhook-secret": secret },
    body: JSON.stringify({
      record: { id: "1", recipient_id: "reader", type: "postLiked", actor_name: "Lina", body_prefix: " liked your post.", target_post_id: "post" },
    }),
  }));
};

/** The two database calls (read, remove an old phone) carry exactly these keys. */
const expectKeys = async (response, apikey, authorization) => {
  assert.deepEqual(await response.json(), { sent: 1 });
  const database = calls.filter((call) => call.url.startsWith("https://db.test"));
  assert.deepEqual(database.map((call) => call.method), ["GET", "DELETE"]);
  for (const call of database) {
    assert.equal(call.headers.get("apikey"), apikey);
    assert.equal(call.headers.get("authorization"), authorization);
  }
  for (const call of calls.filter((call) => !database.includes(call))) {
    const sent = JSON.stringify([call.url, [...call.headers], String(call.body)]);
    assert.ok(!sent.includes(apikey), "the database key left Supabase");
  }
};

test("the default secret key goes only in the apikey header", async () => {
  await expectKeys(await send({ SUPABASE_SECRET_KEYS: secretKeys }), "sb_secret_default", null);
});

test("the new key wins when both are present", async () => {
  await expectKeys(
    await send({ SUPABASE_SECRET_KEYS: secretKeys, SUPABASE_SERVICE_ROLE_KEY: "old" }),
    "sb_secret_default", null);
});

test("the old key is used when the new one is missing", async () => {
  for (const missing of [undefined, "", "{}", '{"other":"sb_secret_other"}']) {
    await expectKeys(
      await send({ SUPABASE_SECRET_KEYS: missing, SUPABASE_SERVICE_ROLE_KEY: "old-key" }),
      "old-key", "Bearer old-key");
  }
});

test("without any key nothing is contacted", async () => {
  await assert.rejects(send({}), /Missing secret: SUPABASE_SERVICE_ROLE_KEY/);
  assert.equal(calls.length, 0);
});

test("a wrong webhook secret is refused", async () => {
  assert.equal((await send({ SUPABASE_SECRET_KEYS: secretKeys }, "wrong")).status, 401);
  assert.equal(calls.length, 0);
});
