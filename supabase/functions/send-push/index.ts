// Sends an alert to the reader's phones.
//
// Called by a database webhook on every insert in public.notifications.
// Setup is described in the README ("Push notifications").

type Alert = {
  id: string;
  recipient_id: string;
  type: string;
  actor_name: string | null;
  body_prefix: string | null;
  primary_bold: string | null;
  middle_text: string | null;
  secondary_bold: string | null;
  body_suffix: string | null;
  target_book_id: string | null;
  target_listing_id: string | null;
  target_post_id: string | null;
  target_proposal_id: string | null;
};

const env = (name: string): string => {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Missing secret: ${name}`);
  return value;
};

/** Headers that read and clean the devices of every reader. */
const databaseHeaders = (): Record<string, string> => {
  const key = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}").default;
  // This key is not a JWT: Supabase refuses it in the Authorization header.
  if (key) return { apikey: key };
  // The old key, until Supabase retires it in 2027.
  const oldKey = env("SUPABASE_SERVICE_ROLE_KEY");
  return { apikey: oldKey, Authorization: `Bearer ${oldKey}` };
};

const base64Url = (data: string | Uint8Array): string => {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : data;
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
};

let cachedToken: { value: string; expiresAt: number } | undefined;

/** Google access token for the Firebase service account. */
async function accessToken(
  account: { client_email: string; private_key: string },
): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt > now + 60) return cachedToken.value;

  const pem = account.private_key.replace(/-----[^-]+-----|\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const unsigned = [
    base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" })),
    base64Url(JSON.stringify({
      iss: account.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    })),
  ].join(".");
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${unsigned}.${base64Url(new Uint8Array(signature))}`,
    }),
  });
  if (!response.ok) {
    throw new Error(`Google sign-in failed: ${await response.text()}`);
  }
  const { access_token, expires_in } = await response.json();
  cachedToken = { value: access_token, expiresAt: now + expires_in };
  return access_token;
}

const sentence = (alert: Alert): string =>
  [
    alert.actor_name,
    alert.body_prefix,
    alert.primary_bold,
    alert.middle_text,
    // A counter or a date, which the app words itself.
    ["listingSaved", "readingReminder"].includes(alert.type) ||
      !alert.secondary_bold || alert.middle_text
      ? null
      : ` · ${alert.secondary_bold}`,
    alert.body_suffix,
  ].filter(Boolean).join("").trim();

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.headers.get("x-webhook-secret") !== env("PUSH_WEBHOOK_SECRET")) {
    return new Response("Not allowed", { status: 401 });
  }
  const { record: alert } = await request.json() as { record: Alert };
  if (!alert?.recipient_id) return new Response("No alert", { status: 400 });

  const tokens = `${env("SUPABASE_URL")}/rest/v1/user_fcm_tokens`;
  const headers = databaseHeaders();
  const found = await fetch(
    `${tokens}?select=token&user_id=eq.${alert.recipient_id}`,
    { headers },
  );
  if (!found.ok) {
    return new Response("Could not read the devices", { status: 502 });
  }
  const devices: { token: string }[] = await found.json();
  if (devices.length === 0) return Response.json({ sent: 0 });

  const account = JSON.parse(env("FIREBASE_SERVICE_ACCOUNT"));
  const token = await accessToken(account);
  // The app opens the right page from these values. FCM accepts only strings.
  const data = Object.fromEntries(
    Object.entries(alert).filter(([name, value]) =>
      typeof value === "string" &&
      (name === "type" || name === "created_at" || name.startsWith("target_"))
    ),
  );

  let sent = 0;
  for (const device of devices) {
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${token}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          message: {
            // The app registers with its Firebase installation id.
            fid: device.token,
            notification: { title: "BookHive", body: sentence(alert) },
            data,
            android: {
              priority: "HIGH",
              notification: { channel_id: "bookhive_notifications" },
            },
          },
        }),
      },
    );
    if (response.ok) {
      sent++;
      continue;
    }
    const error = await response.text();
    if (response.status === 404 || error.includes("UNREGISTERED")) {
      // The app was removed from this phone.
      await fetch(
        `${tokens}?user_id=eq.${alert.recipient_id}&token=eq.${
          encodeURIComponent(device.token)
        }`,
        { method: "DELETE", headers },
      );
    } else {
      console.error(`Push failed (${response.status}): ${error}`);
    }
  }
  return Response.json({ sent });
});
