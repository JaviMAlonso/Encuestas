import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
const cors = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, x-client-info, apikey, content-type','Access-Control-Allow-Methods':'POST, OPTIONS'};
Deno.serve(async (req) => {
  if(req.method==='OPTIONS') return new Response('ok',{headers:cors});
  const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,'Content-Type':'application/json'}});
  if(req.method!=='POST') return json({error:'Método no permitido'},405);
  const url=Deno.env.get('SUPABASE_URL')!, anon=Deno.env.get('SUPABASE_ANON_KEY')!, service=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const auth=req.headers.get('Authorization');if(!auth)return json({error:'Falta autenticación'},401);
  const caller=createClient(url,anon,{global:{headers:{Authorization:auth}}});
  const {data:{user},error:userErr}=await caller.auth.getUser();if(userErr||!user)return json({error:'Sesión no válida'},401);
  const admin=createClient(url,service);
  const {data:actor}=await admin.from('profiles').select('role,active').eq('id',user.id).single();
  if(!actor?.active||actor.role!=='admin')return json({error:'Solo el administrador puede invitar usuarios'},403);
  let body:any;try{body=await req.json()}catch{return json({error:'Solicitud incorrecta'},400)}
  const username=String(body.username||'').trim().toLowerCase(),password=String(body.password||'');
  if(!/^[a-z0-9_]{3,30}$/.test(username))return json({error:'El usuario debe tener entre 3 y 30 caracteres: letras, números o _'},400);
  if(password.length<10)return json({error:'La contraseña debe tener al menos 10 caracteres'},400);
  const email=`${username}@quesitos.app`;
  const {data:created,error:createErr}=await admin.auth.admin.createUser({email,password,email_confirm:true,user_metadata:{username}});
  if(createErr)return json({error:createErr.message},400);
  const {error:profileErr}=await admin.from('profiles').insert({id:created.user.id,username,role:'member',points:5,active:true});
  if(profileErr){await admin.auth.admin.deleteUser(created.user.id);return json({error:'No se pudo crear el perfil: '+profileErr.message},500)}
  return json({ok:true,username});
});
