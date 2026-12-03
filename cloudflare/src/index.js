const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET,POST,PATCH,DELETE,OPTIONS",
  "Access-Control-Allow-Headers": "Authorization,Content-Type",
  "Access-Control-Max-Age": "86400"
};

const json = (data, status = 200) => new Response(JSON.stringify(data), {
  status, headers: { "Content-Type": "application/json; charset=utf-8", ...cors }
});
const now = () => new Date().toISOString();
const id = () => crypto.randomUUID();

function b64url(bytes) {
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}
function encode(value) { return b64url(new TextEncoder().encode(JSON.stringify(value))); }
async function hmacKey(secret) {
  return crypto.subtle.importKey("raw", new TextEncoder().encode(secret), {name:"HMAC",hash:"SHA-256"}, false, ["sign","verify"]);
}
async function issueToken(user, secret) {
  const iat = Math.floor(Date.now()/1000);
  const payload = { sub:user.id, role:user.role, email:user.email, iat, exp:iat+60*60*24*7, jti:id() };
  const unsigned = encode({alg:"HS256",typ:"JWT"}) + "." + encode(payload);
  const sig = await crypto.subtle.sign("HMAC", await hmacKey(secret), new TextEncoder().encode(unsigned));
  return unsigned + "." + b64url(new Uint8Array(sig));
}
async function verifyToken(token, secret) {
  const parts = token.split(".");
  if (parts.length !== 3) return null;
  const unsigned = parts[0]+"."+parts[1];
  const key = await hmacKey(secret);
  const sig = Uint8Array.from(atob(parts[2].replace(/-/g,"+").replace(/_/g,"/")+"===".slice((parts[2].length+3)%4)), c=>c.charCodeAt(0));
  if (!await crypto.subtle.verify("HMAC", key, sig, new TextEncoder().encode(unsigned))) return null;
  const payload = JSON.parse(new TextDecoder().decode(Uint8Array.from(atob(parts[1].replace(/-/g,"+").replace(/_/g,"/")+"===".slice((parts[1].length+3)%4)), c=>c.charCodeAt(0))));
  if (!payload.exp || payload.exp <= Math.floor(Date.now()/1000)) return null;
  return payload;
}
async function passwordHash(password, salt) {
  const material = await crypto.subtle.importKey("raw", new TextEncoder().encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits({name:"PBKDF2",salt:new TextEncoder().encode(salt),iterations:210000,hash:"SHA-256"},material,256);
  return b64url(new Uint8Array(bits));
}
async function bodyJson(request) { try { return await request.json(); } catch { return null; } }
async function auth(request, env) {
  const value = request.headers.get("Authorization") || "";
  if (!value.startsWith("Bearer ")) return null;
  const payload = await verifyToken(value.slice(7), env.JWT_SECRET);
  if (!payload) return null;
  const revoked = await env.DB.prepare("SELECT jti FROM revoked_tokens WHERE jti=? AND expires_at>?").bind(payload.jti, Math.floor(Date.now()/1000)).first();
  if (revoked) return null;
  const user = await env.DB.prepare("SELECT id,email,full_name,role,status FROM users WHERE id=?").bind(payload.sub).first();
  return user && user.status === "active" ? user : null;
}
function requireRole(user, roles) { return user && roles.includes(user.role); }

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null,{status:204,headers:cors});
    if (!env.DB || !env.JWT_SECRET) return json({error:"Backend non configuré."},503);
    try {
      if (request.method === "POST" && url.pathname === "/api/webhooks/stream") {
        if (!env.STREAM_WEBHOOK_SECRET) return json({error:"Webhook non configuré."},503);
        const rawBody = await request.text();
        const header = request.headers.get("Webhook-Signature") || "";
        const parts = Object.fromEntries(header.split(",").map(part => part.trim().split("=",2)));
        const timestamp = Number(parts.time);
        const signature = parts.sig1 || "";
        if (!timestamp || Math.abs(Math.floor(Date.now()/1000)-timestamp) > 300 || !signature) {
          return json({error:"Signature webhook invalide."},401);
        }
        const key = await crypto.subtle.importKey("raw",new TextEncoder().encode(env.STREAM_WEBHOOK_SECRET),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
        const digest = await crypto.subtle.sign("HMAC",key,new TextEncoder().encode(timestamp+"."+rawBody));
        const expected = Array.from(new Uint8Array(digest),b=>b.toString(16).padStart(2,"0")).join("");
        if (expected.length !== signature.length) return json({error:"Signature webhook invalide."},401);
        let mismatch = 0;
        for (let i=0;i<expected.length;i++) mismatch |= expected.charCodeAt(i)^signature.charCodeAt(i);
        if (mismatch !== 0) return json({error:"Signature webhook invalide."},401);
        const event = JSON.parse(rawBody);
        if (event?.uid && event?.readyToStream === true && event?.status?.state === "ready") {
          const live = await env.DB.prepare("SELECT id,title,started_by FROM live_sessions WHERE stream_live_input_uid=? ORDER BY started_at DESC LIMIT 1").bind(env.STREAM_LIVE_INPUT_UID).first();
          const title = live?.title || event?.meta?.name || "Direct vidéo I24H";
          await env.DB.prepare("INSERT INTO replays(id,program_id,title,description,stream_uid,thumbnail_key,duration_seconds,status,published_at,created_by) SELECT ?,NULL,?,?,?,?,?,'published',?,? WHERE NOT EXISTS (SELECT 1 FROM replays WHERE stream_uid=?)")
            .bind(id(),title,"Enregistrement automatique du direct I24H",event.uid,event.thumbnail || null,Math.round(Number(event.duration)||0),now(),live?.started_by || null,event.uid).run();
        }
        return json({ok:true});
      }

      if (request.method === "GET" && url.pathname === "/api/health") {
        return json({service:"i24h-api",status:"ok",database:!!env.DB,storage:!!env.MEDIA,videoLiveConfigured:!!(env.STREAM_LIVE_INPUT_UID&&env.STREAM_RTMP_URL&&env.STREAM_RTMP_KEY&&env.STREAM_PLAYBACK_URL),videoReplayAutoSaveConfigured:env.STREAM_LIVE_RECORDING_MODE==="automatic"&&!!env.STREAM_WEBHOOK_SECRET});
      }

      if (request.method === "POST" && url.pathname === "/api/auth/register") {
        const b = await bodyJson(request);
        if (!b || typeof b.email !== "string" || typeof b.password !== "string" || typeof b.full_name !== "string") return json({error:"Nom, e-mail et mot de passe requis."},400);
        const email = b.email.trim().toLowerCase(), fullName = b.full_name.trim();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || b.password.length < 10 || fullName.length < 2) return json({error:"Informations invalides. Le mot de passe doit contenir au moins 10 caractères."},400);
        const salt = crypto.randomUUID()+crypto.randomUUID();
        const hash = await passwordHash(b.password,salt);
        const userId = id();
        try {
          await env.DB.prepare("INSERT INTO users(id,email,full_name,password_hash,password_salt) VALUES(?,?,?,?,?)").bind(userId,email,fullName,hash,salt).run();
        } catch { return json({error:"Cette adresse e-mail est déjà utilisée."},409); }
        const user = {id:userId,email,full_name:fullName,role:"member"};
        return json({user,token:await issueToken(user,env.JWT_SECRET)},201);
      }

      if (request.method === "POST" && url.pathname === "/api/auth/login") {
        const b = await bodyJson(request);
        if (!b || typeof b.email !== "string" || typeof b.password !== "string") return json({error:"E-mail et mot de passe requis."},400);
        const user = await env.DB.prepare("SELECT id,email,full_name,password_hash,password_salt,role,status FROM users WHERE email=? COLLATE NOCASE").bind(b.email.trim()).first();
        if (!user || user.status !== "active" || await passwordHash(b.password,user.password_salt) !== user.password_hash) return json({error:"Identifiants incorrects."},401);
        const token = await issueToken(user,env.JWT_SECRET);
        delete user.password_hash; delete user.password_salt; delete user.status;
        return json({user,token});
      }

      const user = await auth(request,env);
      if (request.method === "GET" && url.pathname === "/api/auth/me") return user ? json({user}) : json({error:"Authentification requise."},401);
      if (request.method === "POST" && url.pathname === "/api/auth/logout") {
        if (!user) return json({error:"Authentification requise."},401);
        const payload = await verifyToken((request.headers.get("Authorization")||"").slice(7),env.JWT_SECRET);
        await env.DB.prepare("INSERT OR REPLACE INTO revoked_tokens(jti,user_id,expires_at) VALUES(?,?,?)").bind(payload.jti,user.id,payload.exp).run();
        return json({ok:true});
      }
      if (!user) return json({error:"Authentification requise."},401);

      if (url.pathname === "/api/live/status" && request.method === "GET") {
        const session = await env.DB.prepare("SELECT id,title,status,started_at,ended_at FROM live_sessions ORDER BY created_at DESC LIMIT 1").first();
        const live = session?.status === "live";
        return json({
          configured: !!env.STREAM_PLAYBACK_URL,
          live,
          session: session || null,
          playback_url: live ? env.STREAM_PLAYBACK_URL : null
        });
      }
      if (url.pathname === "/api/live/credentials" && request.method === "GET") {
        if (!requireRole(user,["admin","animateur"])) return json({error:"Accès refusé."},403);
        if (!env.STREAM_LIVE_INPUT_UID || !env.STREAM_RTMP_URL || !env.STREAM_RTMP_KEY || !env.STREAM_PLAYBACK_URL) {
          return json({error:"La diffusion vidéo Cloudflare Stream n'est pas configurée."},503);
        }
        return json({
          live_input_uid: env.STREAM_LIVE_INPUT_UID,
          rtmp_url: env.STREAM_RTMP_URL,
          stream_key: env.STREAM_RTMP_KEY,
          playback_url: env.STREAM_PLAYBACK_URL
        });
      }
      if (url.pathname === "/api/live/start" && request.method === "POST") {
        if (!requireRole(user,["admin","animateur"])) return json({error:"Accès refusé."},403);
        if (!env.STREAM_LIVE_INPUT_UID || !env.STREAM_RTMP_URL || !env.STREAM_RTMP_KEY || !env.STREAM_PLAYBACK_URL) {
          return json({error:"La diffusion vidéo Cloudflare Stream n'est pas configurée."},503);
        }
        const b = await bodyJson(request);
        const title = String(b?.title || "Direct vidéo I24H").trim().slice(0,160);
        const startedAt = now();
        await env.DB.prepare("UPDATE live_sessions SET status='ended',ended_at=? WHERE status='live'").bind(startedAt).run();
        const sessionId = id();
        await env.DB.prepare("INSERT INTO live_sessions(id,title,status,stream_live_input_uid,started_by,started_at) VALUES(?,?,'live',?,?,?)")
          .bind(sessionId,title,env.STREAM_LIVE_INPUT_UID,user.id,startedAt).run();
        return json({ok:true,id:sessionId,title,started_at:startedAt},201);
      }
      if (url.pathname === "/api/live/end" && request.method === "POST") {
        if (!requireRole(user,["admin","animateur"])) return json({error:"Accès refusé."},403);
        const endedAt = now();
        await env.DB.prepare("UPDATE live_sessions SET status='ended',ended_at=? WHERE status='live'").bind(endedAt).run();
        return json({ok:true,ended_at:endedAt});
      }

      if (url.pathname === "/api/programs" && request.method === "GET") {
        const rows = await env.DB.prepare("SELECT id,title,description,category,starts_at,ends_at,status FROM programs WHERE status!='cancelled' ORDER BY starts_at LIMIT 200").all();
        return json({data:rows.results||[]});
      }
      if (url.pathname === "/api/programs" && request.method === "POST") {
        if (!requireRole(user,["admin","animateur"])) return json({error:"Accès refusé."},403);
        const b=await bodyJson(request); if(!b?.title||!b?.starts_at) return json({error:"Titre et date de début requis."},400);
        const programId=id();
        await env.DB.prepare("INSERT INTO programs(id,title,description,category,starts_at,ends_at,created_by) VALUES(?,?,?,?,?,?,?)").bind(programId,String(b.title).slice(0,160),b.description||null,b.category||null,b.starts_at,b.ends_at||null,user.id).run();
        return json({id:programId},201);
      }
      if (url.pathname === "/api/replays" && request.method === "GET") {
        const rows=await env.DB.prepare("SELECT id,program_id,title,description,stream_uid,thumbnail_key,duration_seconds,published_at FROM replays WHERE status='published' ORDER BY published_at DESC LIMIT 100").all();
        const data=(rows.results||[]).map(row=>({
          ...row,
          playback_url: row.stream_uid && env.STREAM_PLAYBACK_URL && env.STREAM_LIVE_INPUT_UID
            ? env.STREAM_PLAYBACK_URL.replace(env.STREAM_LIVE_INPUT_UID,row.stream_uid)
            : null
        }));
        return json({data});
      }
      if (url.pathname === "/api/intentions" && request.method === "POST") {
        const b=await bodyJson(request); if(!b?.content || String(b.content).trim().length<3) return json({error:"Votre intention est vide."},400);
        const intentionId=id();
        await env.DB.prepare("INSERT INTO intentions(id,user_id,display_name,content,is_anonymous) VALUES(?,?,?,?,?)").bind(intentionId,user.id,b.is_anonymous?null:user.full_name,String(b.content).trim().slice(0,5000),b.is_anonymous?1:0).run();
        return json({id:intentionId,status:"pending"},201);
      }
      if (url.pathname === "/api/intentions" && request.method === "GET") {
        if (!requireRole(user,["admin","animateur"])) return json({error:"Accès refusé."},403);
        const rows=await env.DB.prepare("SELECT i.id,i.display_name,i.content,i.status,i.created_at,u.email FROM intentions i LEFT JOIN users u ON u.id=i.user_id ORDER BY i.created_at DESC LIMIT 300").all();
        return json({data:rows.results||[]});
      }
      if (url.pathname.startsWith("/api/intentions/") && request.method === "PATCH") {
        if (!requireRole(user,["admin","animateur"])) return json({error:"Accès refusé."},403);
        const intentionId=url.pathname.split("/").pop(), b=await bodyJson(request);
        if(!["approved","rejected","prayed"].includes(b?.status)) return json({error:"Statut invalide."},400);
        await env.DB.prepare("UPDATE intentions SET status=?,moderated_by=?,moderated_at=? WHERE id=?").bind(b.status,user.id,now(),intentionId).run();
        return json({ok:true});
      }
      if (url.pathname === "/api/admin/users" && request.method === "GET") {
        if (!requireRole(user,["admin"])) return json({error:"Accès refusé."},403);
        const rows=await env.DB.prepare("SELECT id,email,full_name,role,status,created_at FROM users ORDER BY created_at DESC LIMIT 500").all();
        return json({data:rows.results||[]});
      }
      if (url.pathname === "/api/admin/users/role" && request.method === "PATCH") {
        if (!requireRole(user,["admin"])) return json({error:"Accès refusé."},403);
        const b=await bodyJson(request);
        if(!b?.user_id || !["admin","animateur","member"].includes(b.role)) return json({error:"Rôle invalide."},400);
        await env.DB.prepare("UPDATE users SET role=?,updated_at=? WHERE id=?").bind(b.role,now(),b.user_id).run();
        return json({ok:true});
      }
      if (url.pathname === "/api/admin/donations" && request.method === "GET") {
        if (!requireRole(user,["admin"])) return json({error:"Accès refusé."},403);
        const rows=await env.DB.prepare("SELECT id,donor_name,amount_minor,currency,provider,status,created_at FROM donations ORDER BY created_at DESC LIMIT 500").all();
        return json({data:rows.results||[]});
      }
      return json({error:"Route introuvable."},404);
    } catch (error) {
      return json({error:"Erreur interne du serveur.",request_id:crypto.randomUUID()},500);
    }
  }
};