# Quesitos privado — base de adaptación

Esta carpeta contiene la primera base técnica para convertir el prototipo local en una aplicación privada instalable. Se conserva `quesitos-demo-original.html` como referencia intacta del diseño y del funcionamiento actual.

## Arquitectura
- Frontend web/PWA: un único código para PC, Android y iPhone.
- Supabase Auth: usuario + contraseña. Se usa un identificador interno `usuario@quesitos.app`; no es una dirección de correo real y no se envían correos.
- Supabase Postgres: perfiles, encuestas y votos.
- Row Level Security (RLS): las tablas exigen sesión y aplican permisos en servidor.
- Edge Function `create-user`: solo un administrador autenticado puede crear cuentas. La clave `service_role` solo existe en el entorno seguro de Supabase.

## Configuración necesaria
1. Crear un proyecto en https://supabase.com/.
2. En Authentication → Providers → Email, mantener habilitado Email/Password y desactivar la confirmación de correo (las cuentas usan identificadores internos y se confirman al crearlas desde la función). No configurar SMTP.
3. En SQL Editor, ejecutar `supabase/migrations/001_initial.sql`.
4. Crear el primer usuario administrador desde Supabase Auth → Users, con email `admin@quesitos.app`, una contraseña robusta y Email Confirmed activado.
5. Insertar su perfil en SQL Editor, sustituyendo el UUID por el ID del usuario creado:

   `insert into public.profiles(id, username, role, points, active) values ('UUID-DEL-ADMIN', 'admin', 'admin', 5, true);`

6. En Project Settings → API, copiar Project URL y la clave `anon`/publishable. Pegarlas en `index.html` en `SUPABASE_URL` y `SUPABASE_ANON_KEY`. Nunca pegar la clave `service_role` en el HTML.
7. Desplegar la función desde la carpeta del proyecto con Supabase CLI:

   `supabase functions deploy create-user`

   La función utiliza `SUPABASE_URL`, `SUPABASE_ANON_KEY` y `SUPABASE_SERVICE_ROLE_KEY`, que Supabase proporciona como secretos de entorno a las Edge Functions.
8. Publicar los archivos estáticos en un hosting HTTPS (por ejemplo, Vercel, Netlify o Cloudflare Pages). HTTPS es necesario para instalar la PWA y proteger las sesiones.

## Estado de esta primera adaptación
- Preparada la pantalla de inicio de sesión por nombre de usuario y contraseña.
- Preparado el alta de usuarios solo por administrador, sin SMTP ni registro público.
- Preparados el esquema de base de datos, las políticas RLS y las tablas para encuestas/votos.
- Preparado el manifiesto y service worker inicial de la PWA.
- **Pendiente de la siguiente iteración:** conectar el diseñador y las vistas de votación del HTML original con las tablas `polls` y `votes`, activar suscripciones Realtime en la interfaz y completar la gestión de miembros/saldos. El prototipo original está incluido sin modificar.

No introducir datos reales hasta completar esa integración y probar las políticas de seguridad con dos cuentas distintas.
