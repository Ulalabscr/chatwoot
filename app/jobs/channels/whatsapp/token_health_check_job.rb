# Ulá Labs: alarma de tokens de WhatsApp.
#
# Sin argumentos (cron diario, config/schedule.yml): revisa todos los canales whatsapp_cloud de
# cuentas activas y avisa si el token no anda, si vence en menos de AVISO_DIAS días o si Chatwoot
# ya marcó el canal para reautorizar (en ese estado descarta los mensajes entrantes).
#
# Con channel_id (lo encola Whatsapp::EmbeddedSignupService al conectar o reconectar): avisa si el
# token nuevo vence, sea cuando sea. Un token de embedded signup que vence significa que la
# configuración de Facebook Login for Business (META_ES_CONFIG_ID del panel) pide tokens de
# 60 días en vez de "Never".
#
# El aviso va por POST JSON a WHATSAPP_TOKEN_ALERT_WEBHOOK_URL (flujo de n8n que lo manda por
# Telegram), con el header X-Ula-Aviso = WHATSAPP_TOKEN_ALERT_SECRET.
class Channels::Whatsapp::TokenHealthCheckJob < ApplicationJob
  queue_as :scheduled_jobs

  AVISO_DIAS = 14

  def perform(channel_id = nil)
    channels = channel_id ? Channel::Whatsapp.where(id: channel_id) : active_cloud_channels
    deadline = channel_id ? nil : AVISO_DIAS.days.from_now
    problems = channels.filter_map { |channel| problem_for(channel, deadline) }
    Rails.logger.info "[WHATSAPP TOKEN] #{channels.size} canal(es) revisados, #{problems.size} con problemas"
    notify(problems, recien_conectado: channel_id.present?) if problems.any?
  end

  private

  def active_cloud_channels
    Channel::Whatsapp.joins(:account).merge(Account.active).where(provider: 'whatsapp_cloud').order(:id).to_a
  end

  # deadline nil = cualquier vencimiento cuenta como problema.
  def problem_for(channel, deadline)
    detail = problem_detail(channel, deadline)
    return if detail.nil?

    Rails.logger.error "[WHATSAPP TOKEN] canal #{channel.id} (cuenta #{channel.account_id}): #{detail}"
    { account_id: channel.account_id, cuenta: channel.account.name, inbox_id: channel.inbox&.id,
      bandeja: channel.inbox&.name, telefono: channel.phone_number, source: channel.provider_config['source'], problema: detail }
  end

  def problem_detail(channel, deadline)
    discarding = channel.reauthorization_required? ? ' Chatwoot lo marcó para reautorizar y descarta los mensajes entrantes.' : ''
    health = Whatsapp::TokenHealthService.new(channel).perform
    return "token inválido: #{health[:error].to_s.chomp('.')}.#{discarding}" unless health[:valid]
    if expiring?(health[:expires_at], deadline)
      return "token #{health[:type]} vence el #{health[:expires_at].in_time_zone('America/Costa_Rica').strftime('%d/%m/%Y')}.#{discarding}"
    end

    discarding.strip.presence
  rescue StandardError => e
    "no se pudo revisar el token: #{e.message.truncate(200)}"
  end

  def expiring?(expires_at, deadline)
    expires_at.present? && (deadline.nil? || expires_at < deadline)
  end

  def notify(problems, recien_conectado:)
    url = ENV.fetch('WHATSAPP_TOKEN_ALERT_WEBHOOK_URL', '')
    if url.blank?
      Rails.logger.error '[WHATSAPP TOKEN] falta WHATSAPP_TOKEN_ALERT_WEBHOOK_URL: el aviso no salió'
      return
    end

    response = HTTParty.post(
      url,
      body: { tipo: 'whatsapp_token', recien_conectado: recien_conectado, texto: alert_text(problems, recien_conectado), canales: problems }.to_json,
      headers: { 'Content-Type' => 'application/json', 'X-Ula-Aviso' => ENV.fetch('WHATSAPP_TOKEN_ALERT_SECRET', '') },
      timeout: 20
    )
    Rails.logger.error "[WHATSAPP TOKEN] el webhook de avisos respondió #{response.code}" unless response.success?
  end

  def alert_text(problems, recien_conectado)
    header = if recien_conectado
               '⚠️ WhatsApp recién conectado con un token que VENCE. Revisar la configuración de Facebook Login for Business ' \
                 '(META_ES_CONFIG_ID): "Token expiration" tiene que ser "Never".'
             else
               "⚠️ WhatsApp: #{problems.size} canal(es) con problemas de token (chequeo diario)."
             end
    lines = problems.map do |p|
      "• #{p[:cuenta]} (cuenta #{p[:account_id]}) · #{p[:telefono]} · bandeja #{p[:inbox_id]}: #{p[:problema]}"
    end
    # Desde el panel no se puede: crearía otra bandeja con el mismo número y Chatwoot la rechaza.
    [header, *lines, 'Arreglo: en Chatwoot, Configuración → Bandejas → la bandeja → Reautorizar (o Reconfigurar).'].join("\n")
  end
end
