import { cookies } from 'next/headers';
import { SignJWT, jwtVerify } from 'jose';
import bcrypt from 'bcryptjs';

const cookieName = 'safra_admin_session';

function secret() {
  const value = process.env.DASHBOARD_SESSION_SECRET;
  if (!value || value.length < 32) throw new Error('DASHBOARD_SESSION_SECRET must be at least 32 characters.');
  return new TextEncoder().encode(value);
}

export async function checkCredentials(email, password) {
  const expected = process.env.DASHBOARD_ADMIN_EMAIL?.trim().toLowerCase();
  const hash = process.env.DASHBOARD_ADMIN_PASSWORD_HASH;
  if (!expected || !hash || !email || !password) return false;
  const validPassword = await bcrypt.compare(password, hash);
  return email.trim().toLowerCase() === expected && validPassword;
}

export async function startSession(email) {
  const token = await new SignJWT({ email, role: 'admin' })
    .setProtectedHeader({ alg: 'HS256' }).setIssuedAt().setExpirationTime('8h').sign(secret());
  (await cookies()).set(cookieName, token, {
    httpOnly: true, secure: process.env.NODE_ENV === 'production',
    sameSite: 'strict', path: '/', maxAge: 8 * 60 * 60,
  });
}

export async function getSession() {
  const token = (await cookies()).get(cookieName)?.value;
  if (!token) return null;
  try {
    const { payload } = await jwtVerify(token, secret(), { algorithms: ['HS256'] });
    if (payload.role !== 'admin' || payload.email !== process.env.DASHBOARD_ADMIN_EMAIL?.trim().toLowerCase()) return null;
    return payload;
  } catch { return null; }
}

export async function endSession() { (await cookies()).delete(cookieName); }
