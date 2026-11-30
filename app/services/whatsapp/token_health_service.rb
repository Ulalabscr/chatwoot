# Ulá Labs: revisa contra Graph API el token guardado en un canal whatsapp_cloud.
#
# Un token vencido no da ningún aviso: Chatwoot marca el canal con reauthorization_required
# y Webhooks::WhatsappEventsJob descarta en silencio todo mensaje entrante ("Inactive WhatsApp
# channel"). Este servicio permite enterarse antes (ver Channels::Whatsapp::TokenHealthCheckJob).
#
# Devuelve { valid:, type:, expires_at:, error: }. expires_at es nil si el token no vence
# (o si no se puede saber, como con los tokens manuales de otra app de Meta).
class Whatsapp::TokenHealthService
  def initialize(channel)
    @channel = channel
    @token = channel.provider_config['api_key']
  end

  def perform
    data = Whatsapp::FacebookApiClient.new.debug_token(@token)['data']
    expires_at = data['expires_at'].to_i
    {
      valid: data['is_valid'] == true,
      type: data['type'],
      expires_at: expires_at.positive? ? Time.zone.at(expires_at) : nil,
      error: data.dig('error', 'message')
    }
  rescue StandardError => e
    # debug_token con el token de la app solo sirve para tokens de esa app. Los canales cargados a mano
    # con un token de otra app ("The App_id in the input_token did not match the Viewing App") se
    # prueban pidiendo el número directamente.
    raise e unless e.message.include?('did not match the Viewing App')

    phone_number_lookup
  end

  private

  def phone_number_lookup
    response = HTTParty.get(
      "#{Whatsapp::FacebookApiClient::BASE_URI}/#{GlobalConfigService.load('WHATSAPP_API_VERSION', 'v22.0')}/" \
      "#{@channel.provider_config['phone_number_id']}",
      query: { fields: 'id' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    )
    error = response.parsed_response.is_a?(Hash) ? response.parsed_response.dig('error', 'message') : nil
    { valid: response.success?, type: nil, expires_at: nil, error: response.success? ? nil : (error || "HTTP #{response.code}") }
  end
end
