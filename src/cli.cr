require "./email_domain_typo_finder"

args = ARGV.dup
if args.empty? || args.includes?("-h") || args.includes?("--help")
  STDERR.puts "usage: email-domain-typo-finder addresses.txt [--domains FILE]\n" \
              "One email address per line. --domains adds your own known domains, one per line. More: https://www.onegtmlab.dev/glossary/email-finder"
  exit 2
end
file = args.shift
extra = [] of String
begin
  until args.empty?
    flag = args.shift
    val = args.shift? || raise ArgumentError.new("#{flag} needs a value")
    case flag
    when "--domains" then extra = EmailDomainTypoFinder.parse_domains(File.read(val))
    else                  raise ArgumentError.new("unknown option #{flag}")
    end
  end
  print EmailDomainTypoFinder.render(EmailDomainTypoFinder.check(File.read(file), extra))
rescue ex : ArgumentError | File::Error
  STDERR.puts "error: #{ex.message}"
  exit 1
end
