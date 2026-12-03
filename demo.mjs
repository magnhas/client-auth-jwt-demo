// Gets an access token with private_key_jwt: a signed JWT instead of a client secret.
import { createPrivateKey, generateKeyPairSync, randomUUID, sign } from "node:crypto";
import { readFileSync } from "node:fs";

const issuer = "http://localhost:8080/realms/master";
const clientId = "jwt-demo";
const key = createPrivateKey(readFileSync(new URL("client-key.pem", import.meta.url)));

const b64 = (obj) => Buffer.from(JSON.stringify(obj)).toString("base64url");
const decode = (jwt) => JSON.parse(Buffer.from(jwt.split(".")[1], "base64url"));

function createAssertion(signingKey) {
  const now = Math.floor(Date.now() / 1000);
  const input = [
    b64({ alg: "RS256", typ: "JWT" }),
    b64({ iss: clientId, sub: clientId, aud: issuer, jti: randomUUID(), iat: now, exp: now + 60 }),
  ].join(".");
  return `${input}.${sign("sha256", Buffer.from(input), signingKey).toString("base64url")}`;
}

async function requestToken(assertion) {
  const res = await fetch(`${issuer}/protocol/openid-connect/token`, {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "client_credentials",
      client_assertion_type: "urn:ietf:params:oauth:client-assertion-type:jwt-bearer",
      client_assertion: assertion,
    }),
  });
  return { status: res.status, body: await res.json() };
}

let failed = false;
function report(title, expectedOk, { status, body }) {
  const ok = (status === 200) === expectedOk;
  failed ||= !ok;
  console.log(`\n${ok ? "✓" : "✗"} ${title}: HTTP ${status}`);
  console.log(status === 200 ? decode(body.access_token) : body);
}

const assertion = createAssertion(key);
console.log("Client assertion:", decode(assertion));

report("Signed with the client's key, accepted", true, await requestToken(assertion));
report("Same assertion sent again, rejected", false, await requestToken(assertion));

const otherKey = generateKeyPairSync("rsa", { modulusLength: 2048 }).privateKey;
report("Signed with an unknown key, rejected", false, await requestToken(createAssertion(otherKey)));

process.exitCode = failed ? 1 : 0;
