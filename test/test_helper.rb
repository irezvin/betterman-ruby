require "minitest/autorun"
require_relative "../lib/bman"

module ManFixtures
  def self.bold(text) = text.gsub(/\S/) { |char| "#{char}\b#{char}" }

  PAGE = <<~PAGE
    FIND(1)              General Commands Manual             FIND(1)

    #{bold "NAME"}
         find - search for files

    #{bold "SYNOPSIS"}
         #{bold "find"} [path]
              [expression]

    #{bold "EXPRESSION"}
         An expression. See -depth below.

       #{bold "GLOBAL OPTIONS"}
         Global options always return true.

         #{bold "-d"}     A synonym for #{bold "-depth"}.

         #{bold "-xdev"}  Do not descend into directories on other
                filesystems.

         #{bold "-mount"} Stay on one filesystem while searching around.
                Same as above.

         #{bold "-depth"}
                Process contents first.

         #{bold "-warn"}, #{bold "-nowarn"}
                Turn warnings on or off.

                If POSIXLY_CORRECT is set, it is unspecified.

                short
                    A nested item.

                Back in the warn item.

    #{bold "VARIABLES"}
         user.name, user.email, author.name, author.email
             Who you are.

         committer.name, committer.email, tagger.name,
         tagger.email
             Who committed.

    #{bold "BUGS"}
         #{bold "GNU find"}.  Has none.

    GNU                                                      FIND(1)
  PAGE

  def document
    BMan::ManSource.parse(PAGE, fallback_title: "find")
  end

  def line_number(document, text)
    document.lines.index { |line| line.text.include?(text) }
  end
end
