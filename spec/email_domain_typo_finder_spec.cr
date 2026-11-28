require "spec"
require "../src/email_domain_typo_finder"


describe EmailDomainTypoFinder do
  it "computes Levenshtein distance" do
    EmailDomainTypoFinder.distance("kitten", "sitting").should eq 3
    EmailDomainTypoFinder.distance("gmail.com", "gmail.com").should eq 0
    EmailDomainTypoFinder.distance("yaho.com", "yahoo.com").should eq 1
    EmailDomainTypoFinder.distance("gmial.com", "gmail.com").should eq 2
    EmailDomainTypoFinder.distance("", "abc").should eq 3
  end

  it "suggests the one close known domain" do
    EmailDomainTypoFinder.suggest("gnail.com", EmailDomainTypoFinder::DEFAULT_DOMAINS).should eq({"gmail.com", 1})
    EmailDomainTypoFinder.suggest("gmial.com", EmailDomainTypoFinder::DEFAULT_DOMAINS).should eq({"gmail.com", 2})
    EmailDomainTypoFinder.suggest("acme.io", EmailDomainTypoFinder::DEFAULT_DOMAINS).should be_nil
    EmailDomainTypoFinder.suggest("gmail.com", EmailDomainTypoFinder::DEFAULT_DOMAINS).should be_nil
  end

  it "allows distance 2 only for domains of 6+ characters" do
    EmailDomainTypoFinder.suggest("ao.cm", EmailDomainTypoFinder::DEFAULT_DOMAINS).should be_nil # 5 chars, distance 2 from aol.com
    EmailDomainTypoFinder.suggest("aol.cm", EmailDomainTypoFinder::DEFAULT_DOMAINS).should eq({"aol.com", 1})
  end

  it "skips a domain close to more than one known domain" do
    EmailDomainTypoFinder.suggest("abd.com", ["abc.com", "abe.com"]).should be_nil
  end

  it "handles the sample: 10 addresses, blank line skipped, 7 typos, 3 clean" do
    r = EmailDomainTypoFinder.check(File.read("sample.txt"))
    r.checked.should eq 10
    r.findings.size.should eq 7
    r.clean.should eq 3
    r.findings.map(&.line).should eq [2, 3, 5, 6, 7, 10, 11]
    r.findings.map(&.distance).should eq [2, 1, 1, 1, 1, 1, 1]
    r.findings.first.suggestion.should eq "ben@gmail.com"
  end

  it "extends the list with a custom domain" do
    EmailDomainTypoFinder.check("a@gmial.com\n", ["gmial.com"]).findings.size.should eq 0
    EmailDomainTypoFinder.check("a@acmee.io\n", ["acme.io"]).findings.first.suggestion.should eq "a@acme.io"
  end

  it "rejects bad lines" do
    expect_raises(ArgumentError, /line 2/) { EmailDomainTypoFinder.check("a@gmail.com\nnot-an-email\n") }
    expect_raises(ArgumentError, /single @/) { EmailDomainTypoFinder.check("a@b@gmail.com\n") }
    expect_raises(ArgumentError, /single @/) { EmailDomainTypoFinder.check("@gmail.com\n") }
  end
end
