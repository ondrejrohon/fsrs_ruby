# frozen_string_literal: true

require 'open3'
require 'rbconfig'

RSpec.describe 'Crash regressions' do
  let(:fsrs) { FsrsRuby.new }
  let(:now) { Time.utc(2024, 1, 1, 12) }
  let(:new_card) { FsrsRuby.create_empty_card(now) }

  describe 'retrievability of a new card' do
    it 'is zero, also at the moment the card is created' do
      [now, now + (5 * 86_400)].each do |time|
        expect(fsrs.get_retrievability(new_card, time, format: false)).to eq(0.0)
        expect(fsrs.get_retrievability(new_card, time)).to eq('0.0%')
      end
    end
  end

  it 'never reports a retrievability above 1' do
    card = fsrs.next(new_card, now, FsrsRuby::Rating::EASY).card

    expect(fsrs.get_retrievability(card, now - (3 * 86_400), format: false)).to eq(1.0)
  end

  it 'parses string dates without the application requiring time' do
    # Separate process, because spec_helper already requires time
    lib = File.expand_path('../../lib', __dir__)
    script = "require 'fsrs_ruby'; print FsrsRuby::TypeConverter.time('2024-01-01T00:00:00Z').to_i"
    output, errors, status = Open3.capture3({ 'RUBYOPT' => nil }, RbConfig.ruby, '-I', lib, '-e', script)

    expect(status).to be_success, errors
    expect(output).to eq('1704067200')
  end
end
