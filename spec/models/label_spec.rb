require 'rails_helper'

describe Label, type: :model do
  subject { Label.new }

  context 'validations' do
    it 'must have a name' do
      subject.valid?

      expect(subject.errors[:name].size).to eq 1
    end

    it 'the name must be unique' do
      Label.create name: 'documentation'
      label = Label.create name: 'documentation'

      expect(label.errors[:name].size).to eq 1
    end
  end
end
