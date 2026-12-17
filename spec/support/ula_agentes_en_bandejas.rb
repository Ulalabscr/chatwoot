# Ulá Labs: en el fork, los agentes quedan como miembros de todas las bandejas de
# su cuenta. Las pruebas de upstream arman las membresías a mano y comprueban
# accesos denegados, así que acá se apaga salvo en las pruebas marcadas con
# :ula_agentes_en_bandejas.
RSpec.configure do |config|
  config.before do |example|
    next if example.metadata[:ula_agentes_en_bandejas]

    # rubocop:disable RSpec/AnyInstance
    allow_any_instance_of(Inbox).to receive(:add_account_agents_as_members)
    allow_any_instance_of(AccountUser).to receive(:add_agent_to_account_inboxes)
    # rubocop:enable RSpec/AnyInstance
  end
end
