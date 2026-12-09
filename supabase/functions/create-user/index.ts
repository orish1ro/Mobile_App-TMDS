/**
 * TMDS Edge Function: create-user
 * ============================================================================
 * MANUAL DEPLOYMENT STEPS:
 * 1. Back up your database and run `supabase_permissions.sql` FIRST (with your
 *    real admin email replacing 'REPLACE_WITH_ADMIN_EMAIL').
 * 2. Confirm your admin row exists in `public.profiles` (role='admin', active=true).
 * 3. Install/open Supabase CLI and run from the project root:
 *      supabase login
 *      supabase link --project-ref noqwotpvucakvksjlrpv
 *      supabase functions deploy create-user
 *    (Supabase automatically provides SUPABASE_URL, SUPABASE_ANON_KEY, and
 *    SUPABASE_SERVICE_ROLE_KEY in the Edge Function runtime environment.
 *    Never put any service role key in the Flutter app or git repo.)
 *
 * OPTION A FALLBACK (if you create a user in Supabase Dashboard instead):
 * Users created in Authentication -> Users have no `profiles` row yet and
 * cannot access the app until an admin inserts one:
 *   INSERT INTO public.profiles (id, email, display_name, role, active)
 *   SELECT id, email, 'Staff Name', 'staff', true
 *   FROM auth.users WHERE lower(email) = lower('staff@example.com')
 *   ON CONFLICT (id) DO UPDATE
 *     SET display_name = EXCLUDED.display_name,
 *         role = EXCLUDED.role,
 *         active = EXCLUDED.active;
 * ============================================================================
 */

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const ALLOWED_MODULES = [
  "dashboard",
  "bookings",
  "payments",
  "archives",
  "employees",
  "materials",
  "reports",
  "services",
] as const;

const ALLOWED_LEVELS = new Set(["none", "view", "edit"]);
const ALLOWED_ROLES = new Set(["admin", "staff"]);
const EMAIL_REGEX = /^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$/;

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function validatePassword(password: string, email: string): string | null {
  if (!password || /\s/.test(password)) {
    return "Password cannot be empty or contain spaces.";
  }
  if (password.length < 8) {
    return "Password must be at least 8 characters.";
  }
  if (!/[A-Z]/.test(password)) {
    return "Password must include at least 1 uppercase letter.";
  }
  if (!/[a-z]/.test(password)) {
    return "Password must include at least 1 lowercase letter.";
  }
  if (!/[0-9]/.test(password)) {
    return "Password must include at least 1 number.";
  }
  if (!/[^A-Za-z0-9\s]/.test(password)) {
    return "Password must include at least 1 symbol.";
  }
  const localPart = email.split("@")[0]?.toLowerCase() ?? "";
  if (localPart.length >= 3 && password.toLowerCase().includes(localPart)) {
    return "Password cannot contain the email name.";
  }
  return null;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
    return jsonResponse(
      { error: "Server configuration error: missing Supabase environment keys." },
      500,
    );
  }

  // 1. Verify caller JWT
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return jsonResponse({ error: "Missing or invalid authorization token." }, 401);
  }

  const callerClient = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: userData, error: userErr } = await callerClient.auth.getUser();
  if (userErr || !userData?.user) {
    return jsonResponse({ error: "Unauthorized: invalid session." }, 401);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey);

  // 2. Verify caller is an active admin
  const { data: callerProfile, error: profErr } = await adminClient
    .from("profiles")
    .select("role, active")
    .eq("id", userData.user.id)
    .maybeSingle();

  if (
    profErr ||
    !callerProfile ||
    callerProfile.role !== "admin" ||
    callerProfile.active !== true
  ) {
    return jsonResponse(
      { error: "Forbidden: only active admins can create users." },
      403,
    );
  }

  // 3. Parse and validate input (never log password)
  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON request body." }, 400);
  }

  const rawEmail = typeof payload.email === "string" ? payload.email.trim().toLowerCase() : "";
  const password = typeof payload.password === "string" ? payload.password : "";
  const rawName = typeof payload.displayName === "string"
    ? payload.displayName.trim().replace(/\s+/g, " ")
    : "";
  const role = typeof payload.role === "string" ? payload.role.trim().toLowerCase() : "staff";
  const rawPerms = (payload.permissions && typeof payload.permissions === "object")
    ? (payload.permissions as Record<string, unknown>)
    : {};

  if (!rawEmail || rawEmail.length > 254 || /\s/.test(rawEmail) || !EMAIL_REGEX.test(rawEmail)) {
    return jsonResponse({ error: "Enter a valid email address." }, 400);
  }
  if (rawName.length < 2 || rawName.length > 60) {
    return jsonResponse({ error: "Display name must be 2 to 60 characters." }, 400);
  }
  if (!ALLOWED_ROLES.has(role)) {
    return jsonResponse({ error: "Role must be 'admin' or 'staff'." }, 400);
  }

  const pwError = validatePassword(password, rawEmail);
  if (pwError) {
    return jsonResponse({ error: pwError }, 400);
  }

  const normalizedPerms: Array<{ module: string; level: string }> = [];
  for (const mod of ALLOWED_MODULES) {
    const rawLevel = rawPerms[mod];
    const level = role === "admin"
      ? "edit"
      : (typeof rawLevel === "string" ? rawLevel.trim().toLowerCase() : "none");
    if (!ALLOWED_LEVELS.has(level)) {
      return jsonResponse(
        { error: `Invalid access level for module '${mod}'.` },
        400,
      );
    }
    normalizedPerms.push({ module: mod, level });
  }

  // 4. Create Auth user
  const { data: created, error: createErr } = await adminClient.auth.admin.createUser({
    email: rawEmail,
    password,
    email_confirm: true,
    user_metadata: { full_name: rawName },
  });

  if (createErr || !created?.user) {
    return jsonResponse(
      { error: createErr?.message ?? "Failed to create auth user." },
      400,
    );
  }

  const newUserId = created.user.id;

  // 5. Insert profile and module_permissions; rollback Auth user on any failure
  const { error: insertProfileErr } = await adminClient.from("profiles").insert({
    id: newUserId,
    email: rawEmail,
    display_name: rawName,
    role,
    active: true,
  });

  if (insertProfileErr) {
    await adminClient.auth.admin.deleteUser(newUserId);
    return jsonResponse(
      { error: `Failed to create user profile: ${insertProfileErr.message}` },
      500,
    );
  }

  const permRows = normalizedPerms.map((p) => ({
    user_id: newUserId,
    module: p.module,
    level: p.level,
  }));

  const { error: insertPermsErr } = await adminClient
    .from("module_permissions")
    .insert(permRows);

  if (insertPermsErr) {
    await adminClient.from("profiles").delete().eq("id", newUserId);
    await adminClient.auth.admin.deleteUser(newUserId);
    return jsonResponse(
      { error: `Failed to save module permissions: ${insertPermsErr.message}` },
      500,
    );
  }

  return jsonResponse({
    user: {
      id: newUserId,
      email: rawEmail,
      displayName: rawName,
      role,
      active: true,
    },
  }, 201);
});
