-- Ranking entre usuarios.
-- Pega este archivo en Supabase > SQL Editor > New query y pulsa "Run" (después de schema.sql).
-- Solo devuelve nombre, XP, racha y lecciones aprobadas: nunca el PIN ni las respuestas.

create or replace function public.ranking(p_limite int default 100)
returns table (
  puesto        bigint,
  nombre        text,
  xp            int,
  racha         int,
  racha_ultimo  text,
  lecciones     int
)
language sql
stable
security definer
set search_path = public
as $$
  with base as (
    select
      p.nombre,
      p.actualizado,
      case when p.datos->>'xp' ~ '^[0-9]{1,9}$' then (p.datos->>'xp')::int else 0 end as xp,
      case when p.datos->'streak'->>'n' ~ '^[0-9]{1,6}$' then (p.datos->'streak'->>'n')::int else 0 end as racha,
      left(coalesce(p.datos->'streak'->>'last', ''), 10) as racha_ultimo,
      (select count(*)::int
         from jsonb_each(case when jsonb_typeof(p.datos->'done') = 'object' then p.datos->'done' else '{}'::jsonb end) e
        where jsonb_typeof(e.value) = 'number' and (e.value::text)::numeric >= 0.75) as lecciones
    from public.perfiles p
    where coalesce(p.datos->>'oculto', 'false') <> 'true'
  )
  select row_number() over (order by xp desc, actualizado asc) as puesto,
         nombre, xp, racha, racha_ultimo, lecciones
    from base
   where xp > 0
   order by puesto
   limit least(greatest(coalesce(p_limite, 100), 1), 100);
$$;

revoke execute on function public.ranking(int) from public;
grant execute on function public.ranking(int) to anon, authenticated;
