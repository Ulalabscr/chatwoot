# Ulá Labs: en el fork, los agentes quedan como miembros de todas las bandejas de
# su cuenta. Las pruebas de upstream arman las membresías a mano y comprueban
# accesos denegados, así que acá se apaga salvo en las pruebas marcadas con
# :ula_agentes_en_bandejas. Es un módulo y no un stub para que valga también en
# los before(:all).
module UlaAgentesEnBandejas
  mattr_accessor :activo, default: false

  module Inbox
    def add_account_agents_as_members
      super if UlaAgentesEnBandejas.activo
    end
  end

  module AccountUser
    def add_agent_to_account_inboxes
      super if UlaAgentesEnBandejas.activo
    end
  end
end

Inbox.prepend(UlaAgentesEnBandejas::Inbox)
AccountUser.prepend(UlaAgentesEnBandejas::AccountUser)

RSpec.configure do |config|
  config.around(:each, :ula_agentes_en_bandejas) do |example|
    UlaAgentesEnBandejas.activo = true
    example.run
  ensure
    UlaAgentesEnBandejas.activo = false
  end
end
