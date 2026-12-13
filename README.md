# English Practice

App web para practicar inglés de nivel intermedio (examen de Bachillerato) desde el celular.

- 381 preguntas de opción múltiple en 14 temas, con explicaciones en español.
- Camino de 45 lecciones en 3 unidades (Básico, Intermedio, Intermedio alto), con XP, niveles, racha y meta diaria.
- Teoría de cada tema con ejemplos traducidos.
- Ronda rápida, simulacro de examen de 30 preguntas y repaso de errores.
- 138 tarjetas de vocabulario en 13 categorías, con repaso espaciado (vuelven a los 1, 3, 7, 14 y 30 días).
- Ranking entre usuarios por XP; cada persona puede ocultarse desde su perfil.
- Perfil con **nombre + PIN de 4 números**, sin correo ni contraseña. El avance se guarda en Supabase y se recupera en cualquier equipo.

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `index.html` | Toda la app (HTML, CSS y JavaScript en un solo archivo). |
| `supabase/schema.sql` | Crea la tabla `perfiles` y las funciones `entrar` y `guardar_perfil` en Supabase. |
| `supabase/ranking.sql` | Crea la función `ranking`, que solo expone nombre, XP, racha y lecciones aprobadas. |
| `vercel.json` | Cabeceras de seguridad para el despliegue en Vercel. |

## Configuración

1. En Supabase, abre **SQL Editor** y ejecuta `supabase/schema.sql` y luego `supabase/ranking.sql`.
2. En `index.html`, las constantes `SB_URL` y `SB_KEY` llevan la URL del proyecto y la **publishable key** (pública por diseño).
   Nunca pongas ahí la secret key ni la service_role.
3. Si `SB_URL` y `SB_KEY` no están configuradas, la app funciona igual, pero guarda el avance solo en el navegador.

## Despliegue

Importa este repositorio en Vercel (**Add New → Project → Import**, Framework Preset: **Other**). Cada push a `main` se publica solo.

## Seguridad

- La tabla `perfiles` tiene RLS activado y sin permisos para la clave pública: solo se accede mediante las dos funciones, que exigen nombre + PIN.
- El PIN se guarda cifrado con bcrypt.
- Tras 5 PIN incorrectos seguidos, el perfil se bloquea 15 minutos.
- Un PIN olvidado no se puede recuperar: el administrador puede borrar la fila del perfil en Supabase.

## Plan gratuito de Supabase

El proyecto se pausa tras 7 días sin uso. Los datos se conservan; se reactiva desde el panel con **Restore project**.
