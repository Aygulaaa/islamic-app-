// Hands the app a short-lived Backblaze B2 download token for the story-art
// bucket. Use it when the bucket is private: the B2 application key stays
// here, in Supabase secrets, and never ships inside the app.
//
// Secrets:
//   supabase secrets set B2_KEY_ID=<application key id>
//   supabase secrets set B2_APPLICATION_KEY=<application key>
//   supabase secrets set B2_BUCKET_NAME=AppAssets1234
//   (optional) B2_FILE_PREFIX=stories/     only files under this prefix
//   (optional) B2_TOKEN_SECONDS=3600       token lifetime, max 604800
//
// The key needs read access to the bucket (a "Read Only" key covers the
// listBuckets, readFiles and shareFiles capabilities used here).
//
// Deploy: supabase functions deploy b2-download-token --no-verify-jwt
//   The app calls this signed out too, with its publishable key
//   (sb_publishable_...), which is not a JWT; with JWT verification on,
//   Supabase would refuse those calls before they reach this code.
// App:    B2_TOKEN_FUNCTION=b2-download-token in .env
//
// Response: { downloadUrl, bucketName, token, expiresIn }. The app downloads
// <downloadUrl>/file/<bucketName>/<path>?Authorization=<token>.

const B2_API = "https://api.backblazeb2.com/b2api/v2";

type Issued = {
  token: string;
  downloadUrl: string;
  bucketName: string;
  expiresAt: number;
};

// Reused across requests while the instance is warm, renewed 10 min early.
let issued: Issued | null = null;

function env(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Missing secret ${name}`);
  return value;
}

async function b2(url: string, init: RequestInit): Promise<Record<string, unknown>> {
  const response = await fetch(url, init);
  const body = await response.json();
  if (!response.ok) {
    throw new Error(`${url.split("/").pop()}: ${response.status} ${body.code ?? ""} ${body.message ?? ""}`);
  }
  return body;
}

async function issue(): Promise<Issued> {
  const seconds = Math.min(Number(Deno.env.get("B2_TOKEN_SECONDS") ?? "3600"), 604800);
  const bucketName = env("B2_BUCKET_NAME");

  const account = await b2(`${B2_API}/b2_authorize_account`, {
    headers: { Authorization: `Basic ${btoa(`${env("B2_KEY_ID")}:${env("B2_APPLICATION_KEY")}`)}` },
  });
  const apiUrl = account.apiUrl as string;
  const authorization = account.authorizationToken as string;
  const allowed = (account.allowed ?? {}) as { bucketId?: string; bucketName?: string };

  // A key restricted to one bucket names it; otherwise look it up.
  let bucketId = allowed.bucketName === bucketName ? allowed.bucketId : undefined;
  if (!bucketId) {
    const listed = await b2(`${apiUrl}/b2api/v2/b2_list_buckets`, {
      method: "POST",
      headers: { Authorization: authorization },
      body: JSON.stringify({ accountId: account.accountId, bucketName }),
    });
    bucketId = (listed.buckets as { bucketId: string }[])[0]?.bucketId;
    if (!bucketId) throw new Error(`Bucket ${bucketName} not found for this key`);
  }

  const download = await b2(`${apiUrl}/b2api/v2/b2_get_download_authorization`, {
    method: "POST",
    headers: { Authorization: authorization },
    body: JSON.stringify({
      bucketId,
      fileNamePrefix: Deno.env.get("B2_FILE_PREFIX") ?? "",
      validDurationInSeconds: seconds,
    }),
  });

  return {
    token: download.authorizationToken as string,
    downloadUrl: account.downloadUrl as string,
    bucketName,
    expiresAt: Date.now() + seconds * 1000,
  };
}

Deno.serve(async () => {
  try {
    if (!issued || issued.expiresAt - Date.now() < 10 * 60 * 1000) {
      issued = await issue();
    }
    return Response.json({
      downloadUrl: issued.downloadUrl,
      bucketName: issued.bucketName,
      token: issued.token,
      expiresIn: Math.floor((issued.expiresAt - Date.now()) / 1000),
    });
  } catch (error) {
    console.error(error);
    return Response.json({ error: String(error) }, { status: 500 });
  }
});
