require 'rails_helper'

RSpec.describe 'Agentes en todas las bandejas de su cuenta', :ula_agentes_en_bandejas do
  let(:account) { create(:account) }

  it 'agrega a los agentes de la cuenta al crear una bandeja, sin los administradores' do
    agent = create(:user, account: account, role: :agent)
    create(:user, account: account, role: :administrator)
    create(:user, account: create(:account), role: :agent)

    expect(create(:inbox, account: account).members).to contain_exactly(agent)
  end

  it 'agrega un agente nuevo a las bandejas que la cuenta ya tiene' do
    inbox = create(:inbox, account: account)
    other_inbox = create(:inbox, account: create(:account))

    agent = create(:user, account: account, role: :agent)

    expect(inbox.members).to contain_exactly(agent)
    expect(other_inbox.members).to be_empty
  end
end
