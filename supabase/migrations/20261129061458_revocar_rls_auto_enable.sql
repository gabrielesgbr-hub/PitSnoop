-- La función del event trigger `ensure_rls` (crea RLS automáticamente en tablas nuevas)
-- no debe poder llamarse por la API. El event trigger sigue funcionando: no depende
-- del permiso EXECUTE de estos roles. Quita el aviso del advisor de seguridad.
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
