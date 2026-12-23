# frozen_string_literal: true

RSpec.describe 'Fuzz seeding' do
  let(:fsrs) { FsrsRuby.new(enable_fuzz: true) }
  let(:now) { Time.utc(2024, 1, 1, 12) }

  def review_card(reps: 3)
    FsrsRuby::Card.new(
      due: now, stability: 50.0, difficulty: 5.0,
      state: FsrsRuby::State::REVIEW, reps: reps, last_review: now - (50 * 86_400)
    )
  end

  def good_interval(card = review_card)
    fsrs.next(card, now, FsrsRuby::Rating::GOOD).card.scheduled_days
  end

  it 'varies between cards with different histories reviewed at the same moment' do
    intervals = Array.new(50) { |reps| good_interval(review_card(reps: reps)) }

    expect(intervals.uniq.size).to be > 5
  end

  it 'does not depend on the wall clock' do
    intervals = Array.new(10) do |i|
      allow(Time).to receive(:now).and_return(Time.at(1_700_000_000 + i))
      good_interval
    end

    expect(intervals.uniq.size).to eq(1)
  end

  it 'schedules the interval that was previewed' do
    preview = fsrs.repeat(review_card, now)

    expect(good_interval).to eq(preview[FsrsRuby::Rating::GOOD].card.scheduled_days)
  end

  it 'uses the custom seed strategy' do
    intervals = Array.new(50) do |i|
      fsrs.use_strategy(:seed, ->(_scheduler) { "card-#{i}" })
      good_interval
    end

    expect(intervals.uniq.size).to be > 5
  end

  it 'supports a card ID that only exists on the original card' do
    card = review_card
    card.define_singleton_method(:card_id) { 'abc' }
    seeds = []
    by_id = FsrsRuby::Strategies.gen_seed_strategy_with_card_id(:card_id)
    fsrs.use_strategy(:seed, ->(scheduler) { by_id.call(scheduler).tap { |seed| seeds << seed } })
    good_interval(card)

    expect(seeds).to eq(['abc4'])
  end

  it 'does not leak the seed into the instance' do
    good_interval

    expect(fsrs.seed).to be_nil
  end

  it 'respects a seed set on the instance' do
    intervals = Array.new(50) do |i|
      fsrs.seed = "seed-#{i}"
      good_interval
    end

    expect(intervals.uniq.size).to be > 5
  end

  it 'matches ts-fsrs 5.2.3 where truncating the hash gave another result' do
    [
      ['s586006_2_27.38', 69.60000000000001, 34, 71],
      ['s1140336_0_53.28', 132.6, 24, 136],
      ['s1496691_0_69.92999999999999', 173.1, 29, 180]
    ].each do |seed, stability, elapsed_days, expected|
      fsrs.seed = seed
      expect(fsrs.next_interval(stability, elapsed_days)).to eq(expected)
    end
  end
end
