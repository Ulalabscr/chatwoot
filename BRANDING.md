# Branding Ulábot — archivos tocados sobre upstream

Parche de marca sobre `ula/v4.20.3` (etiqueta oficial v4.20.3). Solo se cambian **valores**, nunca claves ni placeholders (`{latestChatwootVersion}` etc.).
No tocar `enterprise/` (licencia propietaria; el build CE la borra). No borrar `LICENSE`.

## Qué se cambió
- `config/installation_config.yml`: valores por defecto de INSTALLATION_NAME, BRAND_NAME, BRAND_URL, WIDGET_BRAND_URL, TERMS_URL, PRIVACY_URL (solo aplican a instalaciones nuevas; en la DB actual se actualizan por consola).
- `public/manifest.json`: `name` y `short_name`.
- `app/views/layouts/mailer/base.liquid`, `app/views/devise/mailer/confirmation_instructions.html.erb`: marca de respaldo.
- `app/views/mailers/administrator_notifications/**`: 3 plantillas de borrado de cuenta.
- `app/javascript/dashboard/i18n/locale/{es,en}/`: login, resetPassword, settings, generalSettings, onboarding, conversation, inboxMgmt, integrations, signup.

## Logos e íconos
- `public/brand-assets/logo.svg` (claro, sin eslogan), `logo_dark.svg` (neón sobre transparente), `logo_thumbnail.svg` (cabeza del mono): son PNG embebidos en SVG (no vectores), máx. 640 px de ancho; mismos nombres que upstream.
- `public/{favicon,favicon-badge,android-icon,apple-icon,apple-touch-icon,ms-icon}*.png`: cabeza del mono, mismos tamaños que upstream.
- `public/manifest.json` y meta de `layouts/vueapp.html.erb`: colores `#2781F6` -> `#000000`.

## Rendimiento (ula.4)
- `app/javascript/dashboard/i18n/index.js`: en el `import.meta.glob` solo quedan `en`, `es`, `pt`, `pt_BR` (upstream empaqueta más de 40 idiomas). `fallbackLocale: 'en'` en `entrypoints/dashboard.js` y `v3app.js`. Tras un merge de upstream, este archivo puede dar conflicto: conservar la lista corta.
- Logos SVG reducidos (420 px / 128 px, PNG cuantizado) y PNG de íconos cuantizados; los `<link>` de íconos en `vueapp.html.erb` llevan `?v=ula4` (subir el valor al cambiar íconos).

## Embed en el panel + push con texto (ula.5)
- `app/controllers/dashboard_controller.rb`: `after_action :allow_panel_embedding` quita `X-Frame-Options` y pone `Content-Security-Policy: frame-ancestors 'self' https://panel.ulalabscr.com` (configurable con `PANEL_FRAME_ANCESTOR`). Solo `/app/*` (dashboard y login); el resto de controladores no cambia.
- `app/services/notification/push_notification_service.rb`: `push_message` agrega `body: notification.push_message_body` al payload del push de navegador.
- El redirect tras SSO ya existe en upstream (`sso_account_id` / `sso_conversation_id` en `/app/login`), no se parchea.
- Upstream puede chocar en estos dos archivos al hacer merge: reaplicar a mano.

## Agentes ven todas las bandejas de su cuenta (ula.6)
- `app/models/inbox.rb`: `after_create_commit :add_account_agents_as_members` agrega como miembros a los usuarios con rol `agent` de la cuenta al crearse la bandeja (los administradores ya ven todas).
- `app/models/account_user.rb`: `after_create_commit :add_agent_to_account_inboxes` agrega al agente nuevo a las bandejas que la cuenta ya tiene.
- Motivo: todo cliente entra como `agent` y Chatwoot solo le muestra las bandejas de las que es miembro; sin esto el dueño no ve las conversaciones.
- No cubre un cambio de rol administrator -> agent (se pierde el acceso a todo). Cuentas existentes: backfill por consola (ver abajo).
- Backfill: `Account.find_each { |a| ids = a.account_users.agent.pluck(:user_id); a.inboxes.find_each { |i| m = ids - i.inbox_members.pluck(:user_id); i.add_members(m) if m.any? } }`

## Node de la imagen
- `docker/Dockerfile`: upstream 4.20.3 fija Node 24.22.1; acá va 24.24.0 (parche de seguridad de diciembre 2026). Si upstream fija una versión igual o mayor, quedarse con la de upstream.

## Gemas adelantadas (ula.2)
- `Gemfile.lock`: `rack` 3.2.9 y `websocket-driver` 0.9.2 por avisos de seguridad; upstream las trae desde la v4.21.0. En la próxima subida, quedarse con las de upstream.

## Retorno de Instagram al panel
- `app/controllers/instagram/callbacks_controller.rb`: con `return_to='panel'` y `PANEL_URL`, vuelve a `PANEL_URL/integraciones/instagram/retorno`. Desde 4.20 el state vence a los 15 minutos; ese caso también vuelve al panel.
- No cubre el login unificado de Meta (`INSTAGRAM_UNIFIED_*`): no configurarlo sin adaptar antes este retorno.

## Pendiente
- Archivos i18n poco visibles sin tocar: mfa, labelsMgmt, auditLogs, yearInReview, helpCenter, generalSettings (resto).

## Revisar tras cada merge de upstream
```
grep -rn "Chatwoot" app/javascript/dashboard/i18n/locale/{es,en}/{login,resetPassword,settings,generalSettings,onboarding,conversation,inboxMgmt,integrations,signup}.json
```
