// Supabase Edge Function: manage-accounts
// Supports: create_crew, register_member_qr, register_coach_qr
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const body = await req.json();
    const action = String(body?.action ?? '');

    if (action === 'create_crew') {
      const name = String(body.name ?? '').trim();
      const email = String(body.email ?? '').trim().toLowerCase();
      const password = String(body.password ?? '');
      const role = String(body.role ?? 'trainer');
      const gender = String(body.gender ?? 'male');
      const phone = body.phone ? String(body.phone).trim() : null;
      const branchId = body.branchId ? String(body.branchId).trim() : null;

      if (!name || !email || password.length < 6) {
        return json({ error: 'Name, valid email and password (min 6 chars) are required.' }, 400);
      }

      const { data: authData, error: authErr } = await admin.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
      });
      if (authErr || !authData.user) {
        return json({ error: authErr?.message ?? 'Failed to create auth user.' }, 400);
      }

      const uid = authData.user.id;
      const now = new Date().toISOString();
      const userRow = {
        id: uid,
        role,
        name,
        email,
        phone,
        gender,
        branch_id: branchId,
        active: true,
        created_at: now,
      };
      const { error: dbErr } = await admin.from('users').insert(userRow);
      if (dbErr) {
        await admin.auth.admin.deleteUser(uid);
        return json({ error: dbErr.message }, 400);
      }

      return json({ user: userRow });
    }

    if (action === 'register_member_qr') {
      const trainerId = String(body.trainerId ?? '').trim();
      const branchId = String(body.branchId ?? '').trim();
      const name = String(body.name ?? '').trim();
      const phone = String(body.phone ?? '').replace(/\D/g, '');
      const password = String(body.password ?? '');
      const gender = String(body.gender ?? 'male');
      const trainingType = String(body.trainingType ?? 'one_to_one');
      const age = body.age != null ? Number(body.age) : null;
      const heightCm = body.heightCm != null ? Number(body.heightCm) : null;
      const weightKg = body.weightKg != null ? Number(body.weightKg) : null;
      const goal = body.goal ? String(body.goal).trim() : null;

      if (!trainerId || !name || phone.length < 7 || password.length < 6) {
        return json({ error: 'Invalid member registration payload.' }, 400);
      }

      const email = `m${phone}@members.gymanagy.app`;
      const { data: authData, error: authErr } = await admin.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
      });
      if (authErr || !authData.user) {
        return json({ error: authErr?.message ?? 'Failed to create member auth.' }, 400);
      }

      const uid = authData.user.id;
      const now = new Date().toISOString();

      const { data: trainer } = await admin
        .from('users')
        .select('id, name, branch_id')
        .eq('id', trainerId)
        .maybeSingle();

      const resolvedBranchId = branchId || trainer?.branch_id || '';
      const clientId = uid;

      const { error: clientErr } = await admin.from('clients').insert({
        id: clientId,
        auth_uid: uid,
        name,
        phone,
        gender,
        age,
        height_cm: heightCm,
        weight_kg: weightKg,
        goal,
        trainer_id: trainerId,
        trainer_name: trainer?.name ?? null,
        branch_id: resolvedBranchId,
        training_type: trainingType,
        created_at: now,
      });
      if (clientErr) {
        await admin.auth.admin.deleteUser(uid);
        return json({ error: clientErr.message }, 400);
      }

      const { error: userErr } = await admin.from('users').insert({
        id: uid,
        role: 'client',
        name,
        phone,
        gender,
        branch_id: resolvedBranchId || null,
        client_id: clientId,
        trainer_id: trainerId,
        active: true,
        created_at: now,
      });
      if (userErr) {
        await admin.from('clients').delete().eq('id', clientId);
        await admin.auth.admin.deleteUser(uid);
        return json({ error: userErr.message }, 400);
      }

      await admin.from('requests').insert({
        type: 'coach_join',
        status: 'pending_trainer',
        branch_id: resolvedBranchId,
        created_by_id: uid,
        created_by_name: name,
        created_by_role: 'client',
        created_at: now,
        updated_at: now,
        trainer_id: trainerId,
        trainer_name: trainer?.name ?? null,
        client_id: clientId,
        client_name: name,
        session_type: trainingType,
        coach_accepted: false,
        participant_ids: [uid, trainerId],
        history: [
          {
            byId: uid,
            byName: name,
            role: 'Member',
            action: 'Registered via Coach QR',
            at: now,
          },
        ],
      });

      return json({ uid, email });
    }

    if (action === 'register_coach_qr') {
      const branchId = String(body.branchId ?? '').trim();
      const inviterId = String(body.inviterId ?? '').trim();
      const name = String(body.name ?? '').trim();
      const email = String(body.email ?? '').trim().toLowerCase();
      const password = String(body.password ?? '');
      const phone = body.phone ? String(body.phone).trim() : null;
      const gender = body.gender === 'female' ? 'female' : 'male';
      const shiftType = String(body.shiftType ?? 'morning');
      const startHour = Number(body.startHour ?? 6);
      const endHour = Number(body.endHour ?? 15);
      const days = Array.isArray(body.days) && body.days.length > 0
        ? body.days.map((d: unknown) => Number(d))
        : [1, 2, 3, 4, 6, 7];

      if (!branchId || !name || !email.includes('@') || password.length < 6) {
        return json(
          { error: 'Branch, name, valid email/username, and password (min 6 chars) are required.' },
          400,
        );
      }

      const { data: branch, error: branchErr } = await admin
        .from('branches')
        .select('id, name, manager_id')
        .eq('id', branchId)
        .maybeSingle();

      if (branchErr || !branch) {
        return json({ error: 'Selected branch was not found.' }, 404);
      }

      const { data: authData, error: authErr } = await admin.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
      });
      if (authErr || !authData.user) {
        return json({ error: authErr?.message ?? 'Could not create coach account.' }, 400);
      }

      const uid = authData.user.id;
      const now = new Date().toISOString();
      const schedule = { days, shiftType, startHour, endHour };

      const { error: userErr } = await admin.from('users').insert({
        id: uid,
        role: 'trainer',
        active: false,
        name,
        email,
        phone,
        gender,
        branch_id: branchId,
        manager_id: branch.manager_id ?? null,
        schedule,
        created_at: now,
      });
      if (userErr) {
        await admin.auth.admin.deleteUser(uid);
        return json({ error: userErr.message }, 400);
      }

      const participants = Array.from(
        new Set([uid, inviterId, branch.manager_id].filter((x): x is string => Boolean(x))),
      );

      const { error: reqErr } = await admin.from('requests').insert({
        type: 'coach_onboarding',
        status: 'pending_manager',
        branch_id: branchId,
        created_by_id: uid,
        created_by_name: name,
        created_by_role: 'trainer',
        created_at: now,
        updated_at: now,
        target_user_id: uid,
        target_user_name: name,
        requested_shift: shiftType,
        requested_start_hour: startHour,
        requested_end_hour: endHour,
        requested_days: days,
        participant_ids: participants,
        history: [
          {
            byId: uid,
            byName: name,
            role: 'Trainer',
            action: 'Requested to join via QR',
            at: now,
          },
        ],
      });
      if (reqErr) {
        await admin.from('users').delete().eq('id', uid);
        await admin.auth.admin.deleteUser(uid);
        return json({ error: reqErr.message }, 400);
      }

      return json({ uid, email, status: 'pending_manager' });
    }

    return json({ error: `Unknown action: ${action}` }, 400);
  } catch (e) {
    return json({ error: e instanceof Error ? e.message : String(e) }, 500);
  }
});
