require "./algol68_ls/server"

USAGE = <<-TEXT
  Usage: algol68-ls [--stdio]

  Language server for Algol 68 (SUPPER stropping).

    --stdio      Communicate over stdin/stdout (the default)
    --version    Print the version and exit
    -h, --help   Show this help
  TEXT

# Arguments are parsed by hand: OptionParser would pull in the regex library
# and add a runtime dependency on libpcre2.
ARGV.each do |arg|
  case arg
  when "--stdio"
  when "--version"
    puts "algol68-ls #{Algol68LS::VERSION}"
    exit
  when "-h", "--help"
    puts USAGE
    exit
  else
    STDERR.puts "algol68-ls: unknown option #{arg}\n\n#{USAGE}"
    exit 2
  end
end

# stdout carries the protocol, so logs go to stderr.
Log.setup(:warn, Log::IOBackend.new(STDERR))

STDOUT.sync = false
exit Algol68LS::Server.new(Algol68LS::Transport.new(STDIN, STDOUT)).run
