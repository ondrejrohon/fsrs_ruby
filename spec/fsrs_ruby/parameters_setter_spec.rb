# frozen_string_literal: true

RSpec.describe 'Changing enable_short_term on an existing instance' do
  let(:now) { Time.utc(2024, 1, 1, 12) }
  let(:card) { FsrsRuby.create_empty_card(now) }

  def state_after_good(fsrs)
    fsrs.next(card, now, FsrsRuby::Rating::GOOD).card.state
  end

  it 'switches to long-term scheduling through parameters=' do
    fsrs = FsrsRuby.new
    fsrs.parameters = { enable_short_term: false }

    expect(state_after_good(fsrs)).to eq(FsrsRuby::State::REVIEW)
  end

  it 'switches back to short-term scheduling through parameters=' do
    fsrs = FsrsRuby.new(enable_short_term: false)
    fsrs.parameters = { enable_short_term: true }

    expect(state_after_good(fsrs)).to eq(FsrsRuby::State::LEARNING)
  end

  it 'follows a change made directly on the parameters object' do
    fsrs = FsrsRuby.new
    fsrs.parameters.enable_short_term = false

    expect(state_after_good(fsrs)).to eq(FsrsRuby::State::REVIEW)
  end
end
