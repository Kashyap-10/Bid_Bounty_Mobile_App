import { Client, ID, Query, Users } from 'node-appwrite';

const E164_REGEX = /^\+[1-9]\d{6,14}$/;

function normalizePhone(raw) {
  const cleaned = String(raw || '').replace(/[\s\-()]/g, '');
  if (/^\d{10}$/.test(cleaned)) {
    return `+91${cleaned}`;
  }
  return cleaned;
}

function getTwilioAuthHeader() {
  const accountSid = process.env.TWILIO_ACCOUNT_SID;
  const authToken = process.env.TWILIO_AUTH_TOKEN;
  if (!accountSid || !authToken) {
    throw new Error('Missing TWILIO_ACCOUNT_SID or TWILIO_AUTH_TOKEN env vars.');
  }
  const encoded = Buffer.from(`${accountSid}:${authToken}`).toString('base64');
  return `Basic ${encoded}`;
}

function getVerifyServiceSid() {
  const sid = process.env.TWILIO_VERIFY_SERVICE_SID;
  if (!sid) {
    throw new Error('Missing TWILIO_VERIFY_SERVICE_SID env var.');
  }
  return sid;
}

function getUsersClient() {
  const endpoint = process.env.APPWRITE_FUNCTION_API_ENDPOINT;
  const projectId = process.env.APPWRITE_FUNCTION_PROJECT_ID;
  const apiKey = process.env.APPWRITE_API_KEY;

  if (!endpoint || !projectId || !apiKey) {
    throw new Error(
      'Missing APPWRITE_FUNCTION_API_ENDPOINT, APPWRITE_FUNCTION_PROJECT_ID, or APPWRITE_API_KEY.'
    );
  }

  const client = new Client()
    .setEndpoint(endpoint)
    .setProject(projectId)
    .setKey(apiKey);

  return new Users(client);
}

async function sendViaTwilio(phone) {
  const serviceSid = getVerifyServiceSid();
  const url = `https://verify.twilio.com/v2/Services/${serviceSid}/Verifications`;
  const response = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: getTwilioAuthHeader(),
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: new URLSearchParams({
      To: phone,
      Channel: 'sms',
    }),
  });

  const data = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(data.message || `Twilio send failed (${response.status})`);
  }
}

async function verifyViaTwilio(phone, otp) {
  const serviceSid = getVerifyServiceSid();
  const url = `https://verify.twilio.com/v2/Services/${serviceSid}/VerificationCheck`;
  const response = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: getTwilioAuthHeader(),
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: new URLSearchParams({
      To: phone,
      Code: otp,
    }),
  });

  const data = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(data.message || `Twilio verify failed (${response.status})`);
  }
  return data.status === 'approved';
}

async function findOrCreateUser(users, phone) {
  const existing = await users.list([Query.equal('phone', [phone])]);
  if (existing.users.length > 0) {
    return existing.users[0];
  }

  const user = await users.create(
    ID.unique(),
    undefined, // email
    phone, // phone (E.164)
    undefined, // password
    undefined // name
  );
  await users.updatePhoneVerification(user.$id, true);
  return user;
}

export default async ({ req, res, log, error }) => {
  try {
    const body =
      typeof req.body === 'string'
        ? JSON.parse(req.body || '{}')
        : req.bodyJson || req.body || {};

    const action = String(body.action || '').trim().toLowerCase();
    const phone = normalizePhone(body.phone);
    const otp = String(body.otp || '').trim();

    if (!E164_REGEX.test(phone)) {
      return res.json(
        { ok: false, error: 'Enter a valid phone number in E.164 format (e.g. +919876543210).' },
        400
      );
    }

    const testPhone = process.env.TEST_PHONE ? normalizePhone(process.env.TEST_PHONE) : '';
    const testOtp = String(process.env.TEST_OTP || '').trim();
    const isTestUser = Boolean(testPhone && testOtp && phone === testPhone);

    if (action === 'send') {
      if (isTestUser) {
        log(`Mock OTP skipped Twilio for test phone ${phone}`);
        return res.json({ ok: true, phone, mock: true }, 200);
      }

      await sendViaTwilio(phone);
      log(`Sent Twilio Verify OTP to ${phone}`);
      return res.json({ ok: true, phone, mock: false }, 200);
    }

    if (action === 'verify') {
      if (!otp) {
        return res.json({ ok: false, error: 'OTP is required.' }, 400);
      }

      const approved = isTestUser
        ? otp === testOtp
        : await verifyViaTwilio(phone, otp);

      if (!approved) {
        return res.json({ ok: false, error: 'Invalid or expired OTP.' }, 401);
      }

      const users = getUsersClient();
      const user = await findOrCreateUser(users, phone);
      const token = await users.createToken(user.$id);

      log(`Verified OTP and issued Appwrite token for user ${user.$id}`);
      return res.json(
        {
          ok: true,
          tokenId: token.$id,
          secret: token.secret,
          userId: user.$id,
          phone,
        },
        200
      );
    }

    return res.json({ ok: false, error: 'Invalid action. Use "send" or "verify".' }, 400);
  } catch (err) {
    error(err?.message || String(err));
    return res.json({ ok: false, error: err?.message || 'Internal server error.' }, 500);
  }
};
