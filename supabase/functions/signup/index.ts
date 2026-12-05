import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// إنشاء الحساب من السيرفر: بيأكد الإيميل فورًا، فالتسجيل بيدخل على طول.
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ ok: false, error: "الطريقة غير مسموحة" }, 405);
  }

  try {
    const body = await req.json();
    const name = String(body.name ?? "").trim();
    const email = String(body.email ?? "").trim().toLowerCase();
    const phone = String(body.phone ?? "").trim();
    const password = String(body.password ?? "");
    const userType = String(body.userType ?? body.user_type ?? "");

    if (name.length < 2) {
      return json({ ok: false, error: "اكتب اسم صحيح" });
    }
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
      return json({ ok: false, error: "الإيميل غير صحيح" });
    }
    if (!/^01\d{9}$/.test(phone)) {
      return json({ ok: false, error: "اكتب رقم هاتف مصري صحيح" });
    }
    if (password.length < 6) {
      return json({ ok: false, error: "كلمة المرور لازم ٦ أحرف على الأقل" });
    }
    if (userType !== "carOwner" && userType !== "mechanic") {
      return json({ ok: false, error: "نوع الحساب غير صحيح" });
    }

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      { auth: { persistSession: false, autoRefreshToken: false } },
    );

    // حد ١٠ محاولات في الساعة للعنوان الواحد، و١٠٠ للتطبيق كله.
    const ip =
      (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim() ||
      "unknown";
    const { data: limit, error: limitError } = await admin.rpc(
      "consume_signup_attempt",
      { p_ip: ip },
    );

    if (limitError) {
      return json({ ok: false, error: "تعذر إنشاء الحساب، حاول تاني" }, 500);
    }
    if (limit !== "ok") {
      return json(
        { ok: false, error: "محاولات تسجيل كتير، حاول تاني بعد شوية" },
        429,
      );
    }

    const { data: existing } = await admin
      .from("profiles")
      .select("id")
      .eq("phone", phone)
      .maybeSingle();

    if (existing) {
      return json({ ok: false, error: "رقم الهاتف مستخدم بالفعل" });
    }

    const { data: created, error: createError } = await admin.auth.admin
      .createUser({
        email,
        password,
        email_confirm: true,
        user_metadata: { name, phone, user_type: userType },
      });

    if (createError || !created.user) {
      const message = createError?.message?.toLowerCase() ?? "";
      if (
        message.includes("already") ||
        message.includes("registered") ||
        message.includes("exists")
      ) {
        return json({ ok: false, error: "الإيميل مستخدم بالفعل" });
      }
      return json({ ok: false, error: "تعذر إنشاء الحساب، حاول تاني" });
    }

    const { error: profileError } = await admin.from("profiles").insert({
      id: created.user.id,
      name,
      email,
      phone,
      user_type: userType,
    });

    if (profileError) {
      await admin.auth.admin.deleteUser(created.user.id);
      if (profileError.code === "23505") {
        return json({ ok: false, error: "رقم الهاتف مستخدم بالفعل" });
      }
      return json({ ok: false, error: "تعذر حفظ بيانات الحساب، حاول تاني" });
    }

    return json({ ok: true });
  } catch (_) {
    return json({ ok: false, error: "تعذر إنشاء الحساب، حاول تاني" });
  }
});
