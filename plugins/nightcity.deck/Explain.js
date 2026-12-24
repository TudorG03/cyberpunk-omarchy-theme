// Explains a typed command line from manual pages: which commands it holds, and what
// each flag means. Works on text only, so it can be tested outside the shell.
.pragma library

// Commands that run another command. The value lists their own flags that take a value.
var WRAPPERS = {
  sudo: ["-u", "-g", "-h", "-p", "-C", "-D", "-R", "-T", "-U", "-r", "-t"], doas: ["-u", "-C"],
  env: ["-u", "-C", "-S"], nice: ["-n"], ionice: ["-c", "-n"], nohup: [], time: [], command: [], exec: ["-a"],
  setsid: [], watch: ["-n"], xargs: ["-I", "-L", "-n", "-P", "-s", "-d", "-E", "-a"]
}
// Global flags that take a value and come before a subcommand.
var GLOBAL_VALUES = { git: ["-C", "-c", "--git-dir", "--work-tree"] }
// Commands whose first word may be flags without a dash: tar xzf, ps aux.
var DASHLESS = { tar: /^[A-Za-z]+$/, ps: /^[A-Za-z]+$/, ar: /^[a-zA-Z]+$/ }
var SKIP_SECTIONS = /^(SYNOPSIS|EXAMPLES?|NOTES|BUGS|HISTORY|SEE ALSO|OPTIONS SUMMARY|STANDARDS|COMPATIBILITY|ENVIRONMENT)/i

// ------------------------------------------------------------ command line

// Shell words split into commands at | && || ; and &. Redirections are dropped.
function split(line) {
  var commands = [], words = [], word = null, skipNext = false
  function endWord() {
    if (word !== null && !skipNext) words.push(word)
    if (word !== null) skipNext = false
    word = null
  }
  function endCommand() { endWord(); skipNext = false; if (words.length) commands.push(words); words = [] }
  for (var i = 0; i < line.length; i++) {
    var c = line.charAt(i)
    if (c === "\\") { word = (word || "") + line.charAt(++i) }
    else if (c === "'" || c === "\"") {
      word = word || ""
      for (i++; i < line.length && line.charAt(i) !== c; i++) {
        if (c === "\"" && line.charAt(i) === "\\") i++
        word += line.charAt(i)
      }
    } else if (c === "`" || (c === "$" && line.charAt(i + 1) === "(")) {
      // A substitution is one opaque piece of the word.
      var start = i, depth = 0
      if (c === "`") { i = line.indexOf("`", i + 1); if (i < 0) i = line.length }
      else for (i++; i < line.length; i++) {
        if (line.charAt(i) === "(") depth++
        else if (line.charAt(i) === ")" && --depth === 0) break
      }
      word = (word || "") + line.substring(start, i + 1)
    } else if (/\s/.test(c)) endWord()
    else if (c === ">" || c === "<" || (c === "&" && line.charAt(i + 1) === ">")) {
      if (word !== null && /^\d+$/.test(word)) word = null
      endWord()
      while (/[<>&|]/.test(line.charAt(i + 1))) i++
      skipNext = true
    } else if (c === "|" || c === ";" || c === "&" || c === "\n") endCommand()
    else if (c === "#" && word === null) break
    else word = (word || "") + c
  }
  endCommand()
  return commands
}

// Commands of a line in order: { name, words, sub }. Wrappers and find -exec yield the
// command they run as an entry of its own. `sub` is where a subcommand starts, or -1.
function commands(line) {
  var out = []
  split(line).forEach(function(words) { add(words, out) })
  return out
}

function add(words, out) {
  var i = 0
  while (i < words.length && /^[A-Za-z_]\w*\+?=/.test(words[i])) i++
  if (i >= words.length) return
  var name = words[i].substring(words[i].lastIndexOf("/") + 1)
  var rest = words.slice(i + 1)
  if (name === "") return
  var values = WRAPPERS.hasOwnProperty(name) ? WRAPPERS[name] : null

  if (values) {
    var n = 0
    while (n < rest.length && (/^-./.test(rest[n]) || /^[A-Za-z_]\w*=/.test(rest[n]))) {
      if (rest[n] === "--") { n++; break }
      n += values.indexOf(rest[n]) >= 0 ? 2 : 1
    }
    out.push({ name: name, words: rest.slice(0, n), sub: -1 })
    if (n < rest.length) add(rest.slice(n), out)
    return
  }

  if (name === "find") {
    var own = [], inner = []
    for (var f = 0; f < rest.length; f++) {
      own.push(rest[f])
      if (!/^-(exec|execdir|ok|okdir)$/.test(rest[f])) continue
      var ran = []
      for (f++; f < rest.length && rest[f] !== ";" && !(rest[f] === "+" && rest[f - 1] === "{}"); f++) ran.push(rest[f])
      own.push("{}")
      inner.push(ran)
    }
    out.push({ name: name, words: own, sub: -1 })
    inner.forEach(function(r) { add(r, out) })
    return
  }

  var globals = GLOBAL_VALUES.hasOwnProperty(name) ? GLOBAL_VALUES[name] : []
  var sub = 0
  while (sub < rest.length && rest[sub].charAt(0) === "-") sub += globals.indexOf(rest[sub]) >= 0 ? 2 : 1
  out.push({ name: name, words: rest, sub: sub < rest.length ? sub : -1 })
}

// Manual names to try for a command, most specific first: git-commit, git.
function candidates(cmd) {
  var out = [cmd.name], name = cmd.name
  for (var i = cmd.sub; i >= 0 && i < cmd.words.length && i < cmd.sub + 2; i++) {
    if (!/^[a-z][a-z0-9-]*$/.test(cmd.words[i])) break
    name += "-" + cmd.words[i]
    out.unshift(name)
  }
  return out
}

// ------------------------------------------------------------ manual pages

function clip(text) { return text.length > 500 ? text.substring(0, 499) + "\u2026" : text }
function indent(line) { return line.search(/\S/) }

// One option heading, such as "-f, --file=ARCHIVE": its names and whether it needs a value.
function heading(text) {
  var names = [], value = false
  var parts = text.replace(/\[no-\]/g, "[no-]").split(/,\s+(?=[-+])|,(?=-)|\s+(?:\||or|\/)\s+(?=-)/)
  for (var i = 0; i < parts.length; i++) {
    // "-NUM" and "-<number>" stand for a bare number such as -5.
    if (/^-(NUM|<n>|<num>|<number>)$/i.test(parts[i])) { names.push("-NUM"); continue }
    var m = parts[i].match(/^(--?|\+)(\[no-\])?([A-Za-z0-9?#@%][\w.-]*)(.*)$/)
    if (!m) return null
    names.push(m[1] + m[3])
    if (m[2]) names.push(m[1] + "no-" + m[3])
    // "=FILE", " port", "[addr:]port" need a value; "[=WHEN]", "=true|false" and "(a note)" don't.
    if (/^\s*([^\s\[(:\/;]|\[[^\]]*\]\s*\w)/.test(m[4]) && !/^[=\s]*(true|false)\b/.test(m[4])) value = true
  }
  return { names: names, value: value }
}

// "-A     Select all" -> heading and inline description. `alone` means nothing indented follows.
function splitTerm(text, alone) {
  var gap = text.match(/^(\S.*?)\s{2,}(\S.*)$/)
  // Two spaces may also just end a sentence: "-O2 Optimize even more.  GCC performs".
  var sentence = gap && gap[1].match(/^(-\S+) ([A-Z].*\.)$/)
  if (sentence) return [sentence[1], sentence[2] + " " + gap[2]]
  if (gap) return [gap[1], gap[2]]
  // A six-letter tag fills the manual's tag column, leaving a single space.
  var tight = text.match(/^(-\S+) ([A-Z].*)$/)
  if (tight && (tight[1].length === 6 || alone || /\.$/.test(tight[2])) && /\s/.test(tight[2])) return [tight[1], tight[2]]
  return [text, ""]
}

function parse(raw) {
  var lines = String(raw || "").replace(/[\u2010\u2011\u2212]/g, "-").split("\n")
  var page = { summary: "", options: [], bare: [] }
  var section = ""
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i]
    var at = indent(line)
    if (at < 0) continue
    if (at === 0) { section = line.trim(); continue }
    var text = line.trim()
    if (page.summary === "") {
      // "tar - an archiving utility" in a manual, the first sentence in bash's help.
      if (/^NAME$/i.test(section)) { var s = text.match(/\s[-\u2013\u2014]+\s+(.*)$/); page.summary = s ? s[1] : text; continue }
      if (/^[\w.]+: /.test(section)) { page.summary = text; continue }
    }
    if (SKIP_SECTIONS.test(section)) continue

    var bare = /^[A-Za-z]\s{3,}\S/.test(text)
    if (!bare && !/^[-+]\S/.test(text)) continue

    var next = i + 1
    while (next < lines.length && indent(lines[next]) < 0) next++
    var follows = next < lines.length && indent(lines[next]) > at
    var term = splitTerm(text, !follows)
    if (term[0].length > 160) continue
    var head = bare ? { names: [term[0]], value: false } : heading(term[0])
    if (!head) continue

    var body = term[1] ? [term[1]] : []
    for (var j = term[1] ? i + 1 : next; follows && j < lines.length && indent(lines[j]) > at; j++) body.push(lines[j].trim())
    // "File is of type c:" is only useful with the list that follows it.
    if (/:$/.test(body[body.length - 1] || "")) {
      for (; j < lines.length && (indent(lines[j]) < 0 || indent(lines[j]) > at); j++) body.push(lines[j].trim())
    }
    var option = {
      names: head.names, value: head.value, head: term[0], section: section,
      desc: clip(body.join(" ").replace(/\s+/g, " ").trim()), indent: at, line: i
    }
    ;(bare ? page.bare : page.options).push(option)
  }
  // Headings stacked on consecutive lines share the description under the last one.
  for (var k = page.options.length - 2; k >= 0; k--) {
    var a = page.options[k], b = page.options[k + 1]
    if (a.desc === "" && b.line === a.line + 1 && b.indent === a.indent) a.desc = b.desc
  }
  return page
}

// The option called `name`. When a manual defines it more than once per mode, as pacman
// does under "SYNC OPTIONS (APPLY TO -S)", the mode that was typed wins.
function find(options, name, typed) {
  var best = null, bestScore = -1
  for (var i = 0; i < options.length; i++) {
    if (options[i].names.indexOf(name) < 0) continue
    var modes = options[i].section.match(/-[A-Za-z]\b/g)
    var score = !modes ? 1 : (modes.some(function(m) { return typed.indexOf(m.charAt(1)) >= 0 }) ? 2 : 0)
    // No description, or one that is only a list of other flags.
    if (options[i].desc === "" || /^-/.test(options[i].desc)) score -= 0.5
    if (score > bestScore) { best = options[i]; bestScore = score }
  }
  return best
}

// ------------------------------------------------------------ explanation

// Rows for one command. `pages` are its parsed manuals, most specific first; `last` marks
// the command being typed, which also lists the flags it could still take.
function explain(cmd, pages, last) {
  var base = pages[pages.length - 1]
  var typed = cmd.words.filter(function(w) { return /^-[^-]/.test(w) }).join("")
  var rows = [], flags = 0, suggest = null
  // Commands with whole-word flags, such as find -name, don't bundle single letters.
  var bundles = pages[0].options.filter(function(o) { return /^-[A-Za-z][\w-]{2,}$/.test(o.names[0]) }).length < 5
  function look(name, from) {
    for (var i = 0; i < from.length; i++) { var o = find(from[i].options, name, typed); if (o) return o }
    return null
  }
  function push(flag, option, value) {
    rows.push({ type: "flag", flag: flag, head: option ? option.head : "", value: value || "", desc: option ? (option.desc || "The manual lists this flag without a description.") : "", known: !!option })
  }

  for (var i = 0; i < cmd.words.length; i++) {
    var w = cmd.words[i]
    var from = cmd.sub >= 0 && i < cmd.sub ? [base] : pages
    if (w === "--") break
    var dashless = i === 0 && DASHLESS.hasOwnProperty(cmd.name) && DASHLESS[cmd.name].test(w)
    if (w.charAt(0) !== "-" && !dashless) continue
    flags++
    var atEnd = last && i === cmd.words.length - 1
    if (w === "-") { if (atEnd) suggest = "-"; else flags--; continue }

    // --long, --long=value, and single-dash words such as find's -name.
    var eq = w.indexOf("=")
    var name = eq > 0 ? w.substring(0, eq) : w
    var whole = dashless ? null : look(name, from)
    // ffmpeg's -c:v is -c with a stream specifier.
    if (!whole && !dashless && /^-\w+:/.test(name)) whole = look(name.split(":")[0], from)
    if (!whole && /^-\d+$/.test(w)) {
      whole = look("-NUM", from)
      // head -20 and kill -9 are short for -n 20 and -n 9.
      if (!whole && (whole = look("-n", from))) { push(w, whole, w.substring(1)); continue }
    }
    if (whole) {
      var value = eq > 0 ? w.substring(eq + 1) : ""
      if (eq < 0 && whole.value && /^-\D/.test(w) && i + 1 < cmd.words.length) value = cmd.words[++i]
      push(name, whole, value)
      continue
    }

    // Bundled letters: -xzf file, tar xzf file.
    var found = [], unknown = w.substring(0, 2) === "--" || (!dashless && !bundles)
    var letters = dashless ? w : w.substring(1)
    for (var l = 0; l < letters.length && !unknown; l++) {
      var c = letters.charAt(l)
      var o = dashless && cmd.name !== "tar" ? find(base.bare, c, typed) : look("-" + c, from)
      if (!o) {
        if (l === 0) { unknown = true; break }
        found.push(["-" + c, null, ""])
        continue
      }
      var rest = ""
      if (o.value && !dashless) {
        rest = letters.substring(l + 1)
        if (rest === "" && i + 1 < cmd.words.length) rest = cmd.words[++i]
        found.push(["-" + c, o, rest])
        break
      }
      found.push([(dashless ? "" : "-") + c, o, ""])
    }
    if (!unknown) found.forEach(function(f) { push(f[0], f[1], f[2]) })
    else if (atEnd && !dashless && matching(pages, name).length > 0) suggest = name
    else if (dashless) flags--
    else push(name, null, "")
  }

  if (last && (suggest !== null || flags === 0)) {
    matching(pages, suggest || "-").forEach(function(o) {
      rows.push({ type: "option", flag: "", head: o.head, value: "", desc: o.desc, known: true })
    })
  }
  return rows
}

function matching(pages, prefix) {
  return pages[0].options.filter(function(o) {
    return o.desc !== "" && o.names.some(function(n) { return n.indexOf(prefix) === 0 })
  })
}

// Every row for a line. `manuals` maps a manual's name to its parsed page, or to null
// when there is none; names not looked up yet are left out and listed by missing().
function rows(line, manuals) {
  var out = []
  var list = commands(line)
  list.forEach(function(cmd, i) {
    var names = candidates(cmd)
    if (names.some(function(n) { return manuals[n] === undefined })) return
    var hits = names.filter(function(n) { return manuals[n] !== null })
    var pages = hits.map(function(n) { return manuals[n] })
    out.push({ type: "command", name: hits[0] || cmd.name, summary: pages.length ? pages[0].summary : "", known: pages.length > 0 })
    if (pages.length) out = out.concat(explain(cmd, pages, i === list.length - 1))
  })
  return out
}

function missing(line, manuals) {
  var out = []
  commands(line).forEach(function(cmd) {
    candidates(cmd).forEach(function(n) { if (manuals[n] === undefined && out.indexOf(n) < 0) out.push(n) })
  })
  return out
}

// explain.sh output -> { name: page or null }.
function records(text) {
  var out = {}
  String(text || "").split("\x1e").slice(1).forEach(function(r) {
    var nl = r.indexOf("\n")
    var body = r.substring(nl + 1)
    out[r.substring(0, nl)] = body.trim() === "" ? null : parse(body)
  })
  return out
}
