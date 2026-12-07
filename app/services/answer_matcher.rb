module AnswerMatcher
  COVERAGE = 0.6
  TYPO_TOLERANCE = 0.85
  MIN_PARTIAL = 4

  module_function

  def match?(typed, answer)
    a = squash(typed)
    b = squash(answer)
    return false if a.empty?
    return true if a == b

    short, long = [ a, b ].sort_by(&:length)
    if short.length >= MIN_PARTIAL && short.length.fdiv(long.length) >= COVERAGE
      return true if long.include?(short)
      return true if similarity(short, long[0, short.length]) >= TYPO_TOLERANCE
    end

    similarity(a, b) >= TYPO_TOLERANCE
  end

  def squash(text)
    text.to_s.downcase.unicode_normalize(:nfd)
        .gsub(/\p{Mn}/, "")
        .gsub(/[^\p{L}\p{N}\s]/, "")
        .gsub(/\s+/, "")
  end

  def similarity(a, b)
    longest = [ a.length, b.length ].max
    return 1.0 if longest.zero?

    1 - distance(a, b).fdiv(longest)
  end

  def distance(a, b)
    previous = (0..b.length).to_a
    a.each_char.with_index(1) do |char_a, i|
      current = [ i ]
      b.each_char.with_index(1) do |char_b, j|
        current << [ previous[j] + 1, current[j - 1] + 1, previous[j - 1] + (char_a == char_b ? 0 : 1) ].min
      end
      previous = current
    end
    previous.last
  end
end
