# frozen_string_literal: true

# Expected intervals were generated with ts-fsrs 6.0.1
RSpec.describe 'Interval ordering between ratings' do
  let(:now) { Time.utc(2024, 1, 1, 12) }
  let(:next_day) { now + 86_400 }

  def review_card(stability, difficulty)
    FsrsRuby::Card.new(
      due: now, stability: stability, difficulty: difficulty,
      state: FsrsRuby::State::REVIEW, reps: 3, last_review: now
    )
  end

  def intervals(fsrs, card, time)
    fsrs.repeat(card, time).values.map { |item| item.card.scheduled_days }
  end

  it 'keeps easy after good for short intervals' do
    fsrs = FsrsRuby.new

    expect(intervals(fsrs, review_card(0.5, 9.0), next_day)).to eq([0, 1, 2, 3])
    expect(intervals(fsrs, review_card(1.2, 10.0), next_day)).to eq([0, 2, 3, 4])
    expect(intervals(fsrs, review_card(4.0, 10.0), next_day)).to eq([0, 4, 5, 6])
  end

  it 'orders the first intervals of a new card in long-term mode' do
    fsrs = FsrsRuby.new(enable_short_term: false)

    expect(intervals(fsrs, FsrsRuby.create_empty_card(now), now)).to eq([1, 2, 3, 8])
  end

  it 'still orders reviews in long-term mode' do
    fsrs = FsrsRuby.new(enable_short_term: false)

    expect(intervals(fsrs, review_card(0.5, 9.0), next_day)).to eq([1, 2, 3, 4])
  end

  it 'never exceeds maximum_interval to keep the order' do
    [true, false].each do |short_term|
      fsrs = FsrsRuby.new(maximum_interval: 2, enable_short_term: short_term)

      expect(intervals(fsrs, review_card(0.5, 9.0), next_day).max).to eq(2)
      expect(intervals(fsrs, FsrsRuby.create_empty_card(now), now).max).to eq(2)
    end
  end
end
