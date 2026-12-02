// ATDE-27-T02: pasarela sin reglas. La sesión (verify_jwt) identifica al perfil;
// accept_invites (SQL, solo service_role) decide qué vincular. Ignora el cuerpo del pedido.
import { createClient } from 'npm:@supabase/supabase-js@2';

const admin = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  { auth: { persistSession: false } },
);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'method not allowed' }, 405);

  const jwt = req.headers.get('Authorization')?.replace(/^Bearer /, '') ?? '';
  const { data: { user }, error: authError } = await admin.auth.getUser(jwt);
  if (authError || !user) return json({ error: 'unauthorized' }, 401);

  const { data: linked, error } = await admin.rpc('accept_invites', { profile: user.id });
  if (error) {
    console.error('accept_invites failed', error.code);
    return json({ error: 'internal error' }, 500);
  }
  return json({ linked });
});
