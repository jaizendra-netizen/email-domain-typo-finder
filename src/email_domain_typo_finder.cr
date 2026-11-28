# Find email addresses whose domain looks like a typo of a common mailbox domain.
module EmailDomainTypoFinder
  VERSION = "1.0.0"

  DEFAULT_DOMAINS = %w(gmail.com yahoo.com outlook.com hotmail.com icloud.com aol.com proton.me live.com msn.com)

  # A domain shorter than this only counts as a typo at distance 1.
  MIN_LENGTH_FOR_DISTANCE_2 = 6

  struct Finding
    getter line : Int32
    getter address : String
    getter suggestion : String
    getter distance : Int32

    def initialize(@line, @address, @suggestion, @distance)
    end
  end

  struct Result
    getter findings : Array(Finding)
    getter checked : Int32

    def initialize(@findings, @checked)
    end

    def clean : Int32
      @checked - @findings.size
    end
  end

  # Levenshtein edit distance (insert, delete, substitute; each costs 1).
  def self.distance(a : String, b : String) : Int32
    x = a.chars
    y = b.chars
    prev = (0..y.size).to_a
    x.each_with_index do |cx, i|
      cur = [i + 1]
      y.each_with_index do |cy, j|
        cost = cx == cy ? 0 : 1
        cur << {prev[j + 1] + 1, cur[j] + 1, prev[j] + cost}.min
      end
      prev = cur
    end
    prev.last
  end

  # Reads a list of domains, one per line. Blank lines are skipped.
  def self.parse_domains(text : String) : Array(String)
    text.lines.map(&.strip.downcase).reject(&.empty?)
  end

  # The one known domain this domain is a typo of, with its distance, or nil.
  def self.suggest(domain : String, known : Array(String)) : Tuple(String, Int32)?
    return nil if known.includes?(domain)
    hits = [] of Tuple(String, Int32)
    known.each do |k|
      d = distance(domain, k)
      next unless d == 1 || (d == 2 && domain.size >= MIN_LENGTH_FOR_DISTANCE_2)
      hits << {k, d}
    end
    hits.size == 1 ? hits.first : nil
  end

  def self.check(text : String, extra : Array(String) = [] of String) : Result
    known = (DEFAULT_DOMAINS + extra).uniq
    findings = [] of Finding
    checked = 0
    text.lines.each_with_index do |raw, i|
      addr = raw.strip
      next if addr.empty?
      parts = addr.split("@", remove_empty: false)
      if parts.size != 2 || parts[0].empty? || parts[1].empty?
        raise ArgumentError.new("line #{i + 1}: not an email address with a single @: #{addr}")
      end
      checked += 1
      domain = parts[1].downcase
      if hit = suggest(domain, known)
        findings << Finding.new(i + 1, addr, "#{parts[0]}@#{hit[0]}", hit[1])
      end
    end
    Result.new(findings, checked)
  end

  def self.render(result : Result) : String
    String.build do |s|
      unless result.findings.empty?
        aw = {"address".size, result.findings.max_of(&.address.size)}.max
        sw = {"suggestion".size, result.findings.max_of(&.suggestion.size)}.max
        s << "line".ljust(6) << "address".ljust(aw + 2) << "suggestion".ljust(sw + 2) << "distance\n"
        result.findings.each do |f|
          s << f.line.to_s.ljust(6) << f.address.ljust(aw + 2) << f.suggestion.ljust(sw + 2) << f.distance << "\n"
        end
        s << "\n"
      end
      s << "checked: #{result.checked}\n"
      s << "suspected typos: #{result.findings.size}\n"
      s << "clean: #{result.clean}\n"
    end
  end
end
