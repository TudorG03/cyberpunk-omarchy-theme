// Checks the deck's command explainer against small manual excerpts.
const vm = require("vm"), fs = require("fs")
const c = {}
vm.createContext(c)
vm.runInContext(fs.readFileSync("plugins/nightcity.deck/Explain.js", "utf8").replace(".pragma library", ""), c)

const page = (name, summary, options) => `NAME\n     ${name} - ${summary}\n\nOPTIONS\n${options}`
const text = {
  tar: page("tar", "an archiving utility", `     -x, --extract, --get
            Extract files from an archive.

     -z, --gzip
            Filter the archive through gzip(1).

     -f, --file=ARCHIVE
            Use archive file ARCHIVE.

     --exclude=PATTERN
            Exclude files matching PATTERN.
`),
  grep: page("grep", "print lines that match patterns", `     -i, --ignore-case
            Ignore case.

     -NUM, -C NUM, --context=NUM
            Print NUM lines of context.
`),
  sudo: page("sudo", "run as another user", "     -u user, --user=user\n            Run as user.\n"),
  git: page("git", "the stupid content tracker", "     -C <path>\n         Run in <path>.\n"),
  "git-commit": page("git-commit", "Record changes", "     -a, --all\n         Stage modified files.\n\n     -m <msg>, --message=<msg>\n         Use <msg> as the message.\n"),
  pacman: page("pacman", "package manager", `     -S, --sync
            Synchronize packages.

     -Q, --query
            Query the database.

QUERY OPTIONS (APPLY TO -Q)
     -s, --search <regexp>
            Search installed packages.

SYNC OPTIONS (APPLY TO -S)
     -s, --search <regexp>
            Search the sync databases.
`),
  find: page("find", "search for files", `     -name pattern
            Base of file name.

     -type c
            File is of type c:

            d      directory

     -empty File is empty.

     -print  Print the name.

     -delete
            Delete files.

     -exec command ;
            Execute command.
`),
  ps: page("ps", "report processes", "     a      Lift the restriction.\n\n     u      User-oriented format.\n"),
  head: page("head", "output the first part", "     -n, --lines=[-]NUM\n            print the first NUM lines\n"),
  cd: "cd: cd [-L|-P] [dir]\n    Change the directory.\n    \n    Options:\n      -P        use the physical structure\n"
}
const manuals = c.records(Object.keys(text).map(n => "\x1e" + n + "\n" + text[n]).join(""))

// Rows as short strings: "[name]", "flag=meaning", "?flag" when unknown, "+heading" for a suggestion.
const show = line => {
  for (const n of c.missing(line, manuals)) manuals[n] = null
  return c.rows(line, manuals).map(r =>
    r.type === "command" ? `[${r.name}${r.known ? "" : "?"}]`
      : r.type === "option" ? "+" + r.head
      : r.known ? `${r.flag}${r.value && ":" + r.value}=${r.desc}` : "?" + r.flag).join(" | ")
}
const X = "Extract files from an archive.", Z = "Filter the archive through gzip(1).", F = "Use archive file ARCHIVE."
const cases = [
  ["tar -xzf a.tgz | grep -i foo", `[tar] | -x=${X} | -z=${Z} | -f:a.tgz=${F} | [grep] | -i=Ignore case.`],
  ["tar xzf a.tgz", `[tar] | x=${X} | z=${Z} | f=${F}`],
  ["tar -x --file='my file' && cd -P /", `[tar] | -x=${X} | --file:my file=${F} | [cd] | -P=use the physical structure`],
  ["sudo -u root git -C /x commit -am 'a | b'", "[sudo] | -u:root=Run as user. | [git-commit] | -C:/x=Run in <path>. | -a=Stage modified files. | -m:a | b=Use <msg> as the message."],
  ["pacman -Ss vim", "[pacman] | -S=Synchronize packages. | -s:vim=Search the sync databases."],
  ["pacman -Qs vim", "[pacman] | -Q=Query the database. | -s:vim=Search installed packages."],
  ["find . -type d -empty -exec grep -i x {} \\;", "[find] | -type:d=File is of type c: d directory | -empty=File is empty. | -exec:{}=Execute command. | [grep] | -i=Ignore case."],
  ["ps au", "[ps] | a=Lift the restriction. | u=User-oriented format."],
  ["grep -5 x f 2>&1 > out", "[grep] | -5=Print NUM lines of context."],
  ["head -20 f", "[head] | -20:20=print the first NUM lines"],
  ["tar --ex", "[tar] | +-x, --extract, --get | +--exclude=PATTERN"],
  ["grep", "[grep] | +-i, --ignore-case | +-NUM, -C NUM, --context=NUM"],
  ["grep -q x", "[grep] | ?-q"],
  ["nope -x", "[nope?]"],
  ["grep -i $(tar -x) \"unclosed", "[grep] | -i=Ignore case."]
]
for (const [line, want] of cases) {
  const got = show(line)
  if (got !== want) { console.log(`FAIL: explain ${line}\n  want ${want}\n  got  ${got}`); process.exitCode = 1 }
}
