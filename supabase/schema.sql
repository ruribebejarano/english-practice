-- English Practice: perfiles con nombre + PIN
-- Pega TODO este archivo en Supabase > SQL Editor > New query y pulsa "Run".
-- Se puede ejecutar más de una vez sin problema.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.perfiles (
  nombre_clave    text primary key,          -- nombre en minúsculas (para no duplicar "Ana" y "ana")
  nombre          text not null,             -- nombre tal como lo escribió la persona
  pin_hash        text not null,             -- PIN cifrado con bcrypt (nunca se guarda el PIN real)
  datos           jsonb not null default '{}'::jsonb,  -- todo el avance: respuestas, XP, lecciones, racha
  intentos        int not null default 0,    -- PIN incorrectos seguidos
  bloqueado_hasta timestamptz,
  creado          timestamptz not null default now(),
  actualizado     timestamptz not null default now()
);

-- Nadie puede leer ni escribir la tabla directamente con la clave pública.
-- Solo se entra por las dos funciones de abajo, que exigen nombre + PIN.
alter table public.perfiles enable row level security;
revoke all on public.perfiles from anon, authenticated;

-- Entrar: si el nombre no existe, crea el perfil con ese PIN.
-- Si existe, comprueba el PIN y devuelve el avance guardado.
create or replace function public.entrar(p_nombre text, p_pin text)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  k text := lower(trim(coalesce(p_nombre, '')));
  r public.perfiles;
begin
  if length(k) < 2 or length(k) > 30 then
    return jsonb_build_object('error', 'NOMBRE_INVALIDO');
  end if;
  if coalesce(p_pin, '') !~ '^[0-9]{4}$' then
    return jsonb_build_object('error', 'PIN_INVALIDO');
  end if;

  select * into r from public.perfiles where nombre_clave = k for update;

  if not found then
    insert into public.perfiles (nombre_clave, nombre, pin_hash)
    values (k, trim(p_nombre), crypt(p_pin, gen_salt('bf')));
    return jsonb_build_object('nuevo', true, 'nombre', trim(p_nombre), 'datos', '{}'::jsonb);
  end if;

  if r.bloqueado_hasta is not null and r.bloqueado_hasta > now() then
    return jsonb_build_object('error', 'BLOQUEADO');
  end if;

  if r.pin_hash <> crypt(p_pin, r.pin_hash) then
    -- 5 intentos fallidos seguidos bloquean el perfil 15 minutos
    update public.perfiles
       set intentos = intentos + 1,
           bloqueado_hasta = case when intentos + 1 >= 5 then now() + interval '15 minutes' else null end
     where nombre_clave = k;
    return jsonb_build_object('error', 'PIN_INCORRECTO');
  end if;

  update public.perfiles set intentos = 0, bloqueado_hasta = null where nombre_clave = k;
  return jsonb_build_object('nuevo', false, 'nombre', r.nombre, 'datos', r.datos);
end;
$$;

-- Guardar: reemplaza el avance del perfil, solo con el PIN correcto.
create or replace function public.guardar_perfil(p_nombre text, p_pin text, p_datos jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  k text := lower(trim(coalesce(p_nombre, '')));
  r public.perfiles;
begin
  select * into r from public.perfiles where nombre_clave = k for update;
  if not found then
    return jsonb_build_object('error', 'NO_EXISTE');
  end if;
  if r.bloqueado_hasta is not null and r.bloqueado_hasta > now() then
    return jsonb_build_object('error', 'BLOQUEADO');
  end if;
  if r.pin_hash <> crypt(coalesce(p_pin, ''), r.pin_hash) then
    return jsonb_build_object('error', 'PIN_INCORRECTO');
  end if;
  if pg_column_size(p_datos) > 500000 then
    return jsonb_build_object('error', 'DEMASIADO_GRANDE');
  end if;

  update public.perfiles set datos = p_datos, actualizado = now() where nombre_clave = k;
  return jsonb_build_object('ok', true);
end;
$$;

-- Solo estas dos funciones quedan disponibles para la página.
revoke execute on function public.entrar(text, text) from public;
revoke execute on function public.guardar_perfil(text, text, jsonb) from public;
grant execute on function public.entrar(text, text) to anon, authenticated;
grant execute on function public.guardar_perfil(text, text, jsonb) to anon, authenticated;

-- Para ver quién está practicando (ejecútalo tú en el SQL Editor cuando quieras):
-- select nombre, (datos->>'xp')::int as xp, actualizado from public.perfiles order by actualizado desc;
