-- =====================================================================
-- Esquema inicial: App tipo Uber para mecánicos
-- Tablas, RLS, triggers, RPCs, buckets de Storage y Realtime.
-- =====================================================================

create extension if not exists postgis with schema extensions;
create schema if not exists private;

-- ---------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------
create type public.rol_usuario as enum ('cliente', 'mecanico');
create type public.estado_servicio as enum
  ('pendiente', 'aceptado', 'en_camino', 'en_sitio', 'finalizado', 'cancelado');

-- ---------------------------------------------------------------------
-- Tablas
-- ---------------------------------------------------------------------
create table public.perfiles (
  id uuid primary key references auth.users (id) on delete cascade,
  rol public.rol_usuario not null,
  nombre text not null check (char_length(nombre) between 1 and 100),
  telefono text,
  fecha_nacimiento date,
  avatar_url text,
  creado_en timestamptz not null default now()
);

create table public.mecanicos (
  id uuid primary key references public.perfiles (id) on delete cascade,
  especialidades text[] not null default '{}',
  ine_url text,
  disponible boolean not null default false,
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  ubicacion extensions.geography(point, 4326) generated always as (
    case when lat is not null and lng is not null then
      extensions.st_setsrid(extensions.st_makepoint(lng, lat), 4326)::extensions.geography
    end
  ) stored,
  calificacion_prom numeric(3, 2) not null default 0,
  -- Regla: el mecánico necesita INE subida para ponerse disponible.
  constraint disponible_requiere_ine check (not disponible or ine_url is not null)
);

create table public.vehiculos (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid not null default auth.uid() references public.perfiles (id) on delete cascade,
  marca text not null,
  modelo text not null,
  anio smallint check (anio between 1950 and 2100),
  placas text,
  color text,
  creado_en timestamptz not null default now()
);
create index vehiculos_cliente_id_idx on public.vehiculos (cliente_id);

create table public.servicios (
  id uuid primary key default gen_random_uuid(),
  cliente_id uuid not null default auth.uid() references public.perfiles (id) on delete cascade,
  mecanico_id uuid references public.mecanicos (id) on delete set null,
  vehiculo_desc text not null,
  tipo_falla text not null,
  descripcion text,
  motor_enciende boolean not null default false,
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  ubicacion extensions.geography(point, 4326) generated always as (
    extensions.st_setsrid(extensions.st_makepoint(lng, lat), 4326)::extensions.geography
  ) stored,
  mecanico_lat double precision,
  mecanico_lng double precision,
  estado public.estado_servicio not null default 'pendiente',
  precio_acordado numeric(10, 2) check (precio_acordado >= 0),
  creado_en timestamptz not null default now(),
  aceptado_en timestamptz,
  finalizado_en timestamptz
);
create index servicios_cliente_id_idx on public.servicios (cliente_id);
create index servicios_mecanico_id_idx on public.servicios (mecanico_id);
create index servicios_pendientes_ubicacion_idx on public.servicios
  using gist (ubicacion) where estado = 'pendiente';
-- Regla: un servicio activo a la vez por cliente y por mecánico.
create unique index servicio_activo_por_cliente on public.servicios (cliente_id)
  where estado in ('pendiente', 'aceptado', 'en_camino', 'en_sitio');
create unique index servicio_activo_por_mecanico on public.servicios (mecanico_id)
  where estado in ('aceptado', 'en_camino', 'en_sitio');

create table public.fotos_servicio (
  id uuid primary key default gen_random_uuid(),
  servicio_id uuid not null references public.servicios (id) on delete cascade,
  url text not null,
  creado_en timestamptz not null default now()
);
create index fotos_servicio_servicio_id_idx on public.fotos_servicio (servicio_id);

create table public.calificaciones (
  id uuid primary key default gen_random_uuid(),
  servicio_id uuid not null references public.servicios (id) on delete cascade,
  autor_id uuid not null default auth.uid() references public.perfiles (id) on delete cascade,
  destinatario_id uuid not null references public.perfiles (id) on delete cascade,
  estrellas smallint not null check (estrellas between 1 and 5),
  comentario text,
  creado_en timestamptz not null default now(),
  -- Regla: una calificación por parte y por servicio.
  unique (servicio_id, autor_id)
);
create index calificaciones_destinatario_id_idx on public.calificaciones (destinatario_id);
create index calificaciones_autor_id_idx on public.calificaciones (autor_id);

-- ---------------------------------------------------------------------
-- Funciones auxiliares para RLS (schema privado, no expuesto por la API)
-- ---------------------------------------------------------------------
create function private.rol_actual()
returns public.rol_usuario
language sql stable security definer set search_path = ''
as $$
  select rol from public.perfiles where id = (select auth.uid());
$$;

-- ¿El usuario actual comparte algún servicio con p_otro?
create function private.comparte_servicio(p_otro uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.servicios s
    where (s.cliente_id = (select auth.uid()) and s.mecanico_id = p_otro)
       or (s.mecanico_id = (select auth.uid()) and s.cliente_id = p_otro)
  );
$$;

grant usage on schema private to authenticated;

-- ---------------------------------------------------------------------
-- Triggers
-- ---------------------------------------------------------------------

-- Crea el perfil al registrarse, con los metadatos enviados en signUp.
create function private.crear_perfil_nuevo_usuario()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  v_rol public.rol_usuario := coalesce(new.raw_user_meta_data ->> 'rol', 'cliente')::public.rol_usuario;
begin
  insert into public.perfiles (id, rol, nombre, telefono, fecha_nacimiento)
  values (
    new.id,
    v_rol,
    coalesce(nullif(new.raw_user_meta_data ->> 'nombre', ''), split_part(new.email, '@', 1)),
    nullif(new.raw_user_meta_data ->> 'telefono', ''),
    nullif(new.raw_user_meta_data ->> 'fecha_nacimiento', '')::date
  );
  if v_rol = 'mecanico' then
    insert into public.mecanicos (id) values (new.id);
  end if;
  return new;
end;
$$;

create trigger al_crear_usuario
  after insert on auth.users
  for each row execute function private.crear_perfil_nuevo_usuario();

-- Antes de crear un aviso: forzar estado inicial y cancelar los pendientes
-- expirados (> 30 min) del cliente para que no bloqueen el nuevo.
create function private.preparar_nuevo_servicio()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.estado := 'pendiente';
  new.mecanico_id := null;
  new.creado_en := now();
  update public.servicios
     set estado = 'cancelado'
   where cliente_id = new.cliente_id
     and estado = 'pendiente'
     and creado_en < now() - interval '30 minutes';
  return new;
end;
$$;

create trigger antes_de_insertar_servicio
  before insert on public.servicios
  for each row execute function private.preparar_nuevo_servicio();

-- Valida transiciones de estado y quién puede cambiar qué.
create function private.validar_cambio_servicio()
returns trigger
language plpgsql set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_transicion text := old.estado::text || '>' || new.estado::text;
begin
  -- Sin usuario (SQL editor / service role): sin restricciones.
  if v_uid is null then
    return new;
  end if;

  if new.estado is distinct from old.estado then
    if v_transicion = 'pendiente>aceptado'
       and old.mecanico_id is null and new.mecanico_id = v_uid then
      new.aceptado_en := now();
    elsif new.estado = 'cancelado'
       and old.estado in ('pendiente', 'aceptado', 'en_camino', 'en_sitio')
       and v_uid in (old.cliente_id, old.mecanico_id) then
      null;
    elsif v_uid = old.mecanico_id
       and v_transicion in ('aceptado>en_camino', 'en_camino>en_sitio', 'en_sitio>finalizado') then
      if new.estado = 'finalizado' then
        new.finalizado_en := now();
      end if;
    else
      raise exception 'Cambio de estado no permitido: %', v_transicion;
    end if;
  end if;

  if v_uid is distinct from new.mecanico_id and (
       new.mecanico_lat is distinct from old.mecanico_lat
    or new.mecanico_lng is distinct from old.mecanico_lng
    or new.precio_acordado is distinct from old.precio_acordado) then
    raise exception 'Solo el mecánico asignado puede cambiar ubicación o precio';
  end if;

  return new;
end;
$$;

create trigger antes_de_actualizar_servicio
  before update on public.servicios
  for each row execute function private.validar_cambio_servicio();

-- Recalcula el promedio del mecánico calificado.
create function private.recalcular_calificacion()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  update public.mecanicos
     set calificacion_prom = coalesce((
       select round(avg(estrellas), 2) from public.calificaciones
        where destinatario_id = new.destinatario_id), 0)
   where id = new.destinatario_id;
  return new;
end;
$$;

create trigger despues_de_calificar
  after insert on public.calificaciones
  for each row execute function private.recalcular_calificacion();

revoke execute on all functions in schema private from public, anon;
grant execute on function private.rol_actual(), private.comparte_servicio(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- RPCs (artefactos web expuestos por PostgREST)
-- ---------------------------------------------------------------------

-- Avisos pendientes, no expirados, dentro del radio (km), del más cercano al más lejano.
create function public.avisos_cercanos(
  p_lat double precision,
  p_lng double precision,
  p_radio_km double precision default 10
)
returns table (
  id uuid,
  tipo_falla text,
  descripcion text,
  vehiculo_desc text,
  motor_enciende boolean,
  lat double precision,
  lng double precision,
  creado_en timestamptz,
  distancia_m double precision
)
language sql stable security invoker set search_path = ''
as $$
  select s.id, s.tipo_falla, s.descripcion, s.vehiculo_desc, s.motor_enciende,
         s.lat, s.lng, s.creado_en,
         extensions.st_distance(s.ubicacion, p.punto) as distancia_m
    from public.servicios s,
         (select extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography as punto) p
   where s.estado = 'pendiente'
     and s.mecanico_id is null
     and s.creado_en > now() - interval '30 minutes'
     and extensions.st_dwithin(s.ubicacion, p.punto, p_radio_km * 1000)
   order by distancia_m;
$$;

-- Aceptación atómica: gana el primero. Regresa true si este mecánico se lo quedó.
create function public.aceptar_servicio(p_servicio_id uuid)
returns boolean
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if not exists (select 1 from public.mecanicos where id = v_uid and disponible) then
    raise exception 'Debes estar disponible (con INE subida) para aceptar servicios';
  end if;
  if exists (select 1 from public.servicios
              where mecanico_id = v_uid and estado in ('aceptado', 'en_camino', 'en_sitio')) then
    raise exception 'Ya tienes un servicio activo';
  end if;

  update public.servicios
     set mecanico_id = v_uid, estado = 'aceptado'
   where id = p_servicio_id
     and estado = 'pendiente'
     and mecanico_id is null
     and creado_en > now() - interval '30 minutes';
  return found;
end;
$$;

revoke execute on function public.avisos_cercanos(double precision, double precision, double precision) from public, anon;
revoke execute on function public.aceptar_servicio(uuid) from public, anon;
grant execute on function public.avisos_cercanos(double precision, double precision, double precision) to authenticated;
grant execute on function public.aceptar_servicio(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- Privilegios por columna (lo que no se otorga, no se puede escribir)
-- ---------------------------------------------------------------------
revoke all on public.perfiles, public.mecanicos, public.vehiculos, public.servicios,
              public.fotos_servicio, public.calificaciones from anon, authenticated;

grant select on public.perfiles, public.mecanicos, public.vehiculos, public.servicios,
                public.fotos_servicio, public.calificaciones to authenticated;

grant update (nombre, telefono, fecha_nacimiento, avatar_url) on public.perfiles to authenticated;
grant update (especialidades, ine_url, disponible, lat, lng) on public.mecanicos to authenticated;
grant insert, update, delete on public.vehiculos to authenticated;
grant insert (cliente_id, vehiculo_desc, tipo_falla, descripcion, motor_enciende, lat, lng)
  on public.servicios to authenticated;
grant update (estado, mecanico_lat, mecanico_lng, precio_acordado) on public.servicios to authenticated;
grant insert (servicio_id, url) on public.fotos_servicio to authenticated;
grant insert (servicio_id, autor_id, destinatario_id, estrellas, comentario)
  on public.calificaciones to authenticated;

-- ---------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------
alter table public.perfiles enable row level security;
alter table public.mecanicos enable row level security;
alter table public.vehiculos enable row level security;
alter table public.servicios enable row level security;
alter table public.fotos_servicio enable row level security;
alter table public.calificaciones enable row level security;

-- perfiles: el propio, o la contraparte de un servicio compartido.
create policy perfiles_select on public.perfiles for select to authenticated
  using (id = (select auth.uid()) or private.comparte_servicio(id));
create policy perfiles_update on public.perfiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- mecanicos: igual que perfiles.
create policy mecanicos_select on public.mecanicos for select to authenticated
  using (id = (select auth.uid()) or private.comparte_servicio(id));
create policy mecanicos_update on public.mecanicos for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- vehiculos: solo el dueño.
create policy vehiculos_dueno on public.vehiculos for all to authenticated
  using (cliente_id = (select auth.uid())) with check (cliente_id = (select auth.uid()));

-- servicios: las partes; los mecánicos además ven los pendientes (para Realtime).
create policy servicios_select on public.servicios for select to authenticated
  using (
    cliente_id = (select auth.uid())
    or mecanico_id = (select auth.uid())
    or (estado = 'pendiente' and (select private.rol_actual()) = 'mecanico')
  );
create policy servicios_insert on public.servicios for insert to authenticated
  with check (cliente_id = (select auth.uid()) and (select private.rol_actual()) = 'cliente');
create policy servicios_update on public.servicios for update to authenticated
  using ((select auth.uid()) in (cliente_id, mecanico_id))
  with check ((select auth.uid()) in (cliente_id, mecanico_id));

-- fotos_servicio: las ve quien ve el servicio; las sube el cliente dueño.
create policy fotos_select on public.fotos_servicio for select to authenticated
  using (exists (select 1 from public.servicios s where s.id = servicio_id));
create policy fotos_insert on public.fotos_servicio for insert to authenticated
  with check (exists (
    select 1 from public.servicios s
     where s.id = servicio_id and s.cliente_id = (select auth.uid())));

-- calificaciones: públicas para usuarios autenticados (perfil del mecánico).
-- Solo se califica un servicio finalizado, a la contraparte, una vez.
create policy calificaciones_select on public.calificaciones for select to authenticated
  using (true);
create policy calificaciones_insert on public.calificaciones for insert to authenticated
  with check (
    autor_id = (select auth.uid())
    and exists (
      select 1 from public.servicios s
       where s.id = servicio_id
         and s.estado = 'finalizado'
         and ((s.cliente_id = autor_id and s.mecanico_id = destinatario_id)
           or (s.mecanico_id = autor_id and s.cliente_id = destinatario_id)))
  );

-- ---------------------------------------------------------------------
-- Realtime: tracking en vivo y avisos nuevos.
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table public.servicios;

-- ---------------------------------------------------------------------
-- Storage: cada usuario escribe solo en la carpeta <su uid>/...
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public) values
  ('fotos-servicio', 'fotos-servicio', true),
  ('avatares', 'avatares', true),
  ('ine', 'ine', false)
on conflict (id) do nothing;

create policy storage_select_propio on storage.objects for select to authenticated
  using (bucket_id in ('fotos-servicio', 'avatares', 'ine')
         and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy storage_insert_propio on storage.objects for insert to authenticated
  with check (bucket_id in ('fotos-servicio', 'avatares', 'ine')
              and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy storage_update_propio on storage.objects for update to authenticated
  using (bucket_id in ('fotos-servicio', 'avatares', 'ine')
         and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy storage_delete_propio on storage.objects for delete to authenticated
  using (bucket_id in ('fotos-servicio', 'avatares', 'ine')
         and (storage.foldername(name))[1] = (select auth.uid())::text);
