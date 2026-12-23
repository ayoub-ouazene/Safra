import { NextResponse } from 'next/server';
import { getSession } from '../../../lib/auth';
import { api } from '../../../lib/api';

export async function GET(_request, context) {
  if (!await getSession()) return new NextResponse('Unauthorized', { status: 401 });
  const { id } = await context.params;
  if (!/^[0-9a-f-]{36}$/i.test(id)) return new NextResponse('Not found', { status: 404 });
  try {
    const { url } = await api(`/documents/${id}/access`);
    return NextResponse.redirect(url, { status: 302, headers: { 'Cache-Control': 'private, no-store' } });
  } catch { return new NextResponse('Document unavailable', { status: 404 }); }
}
