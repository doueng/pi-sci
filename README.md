# pi-sci

Clojure codemode for [Pi](https://pi.dev), the coding agent. The model
writes one small Clojure program instead of a chain of tool calls; the
program runs in [SCI](https://github.com/babashka/sci) inside Pi's own
QuickJS sandbox, calls Pi's tools, and prints only what it needs.

```clojure
(let [[log files] (await (all [(jj/log {:revisions "@-" :limit 1})
                               (search/files "*.cljs" {:path "src"})]))]
  (text {:parent (:description (first (:items log)))
         :cljs (:items files)}))
;; {:parent "Add fs/glob\n", :cljs ["pi/commands.cljs" "pi/library.cljs" "pi/sci.cljs"]}
```

Pi still runs every tool, applies its guards and hooks, and counts tokens.
JavaScript input is rejected; there is no fallback evaluator.

## What it adds

- `codemode` takes Clojure only, with `await`, `all` and `all-settled` for
  tool calls, and readable errors with hints for common mistakes.
- Namespaces that return data instead of text: `fs` (read, JSON and JSONL
  readers, glob, list, stat), `search` (Pi's grep and find as records),
  `jj`, `make`, `guix` and `sys`. Pi's own tools stay callable as `tools/...`.
- `defsession` keeps helpers and small values on the session branch, so a
  later call can reuse them.
- An output budget that clips large blocks to head and tail with the exact
  `fs/read` call for the rest.

## Install

Needs Pi 1.5 or newer, the Clojure CLI with a JDK (to build the SCI bundle),
Node.js 22.19 or newer and npm.

    git clone https://github.com/doueng/pi-sci ~/src/pi-sci
    cd ~/src/pi-sci && ./build.bb
    pi install ~/src/pi-sci

Then make SCI the only codemode evaluator by merging
[settings.example.json](settings.example.json) into `~/.pi/agent/settings.json`,
and optionally append [guidance.md](guidance.md) to `~/.pi/agent/AGENTS.md`.
Restart Pi or type `/reload`. `(text (+ 1 2))` should show a call titled
codemode · SCI.

## Learn more

- The guide, with how it works from the ground up: https://doueng.github.io/pi-sci/
- [REFERENCE.md](REFERENCE.md): the reference the model reads.
- [manual.html](manual.html): tutorial, how-to guides and design.
- [eval/RESULTS.md](eval/RESULTS.md): what SCI costs and buys against plain
  Pi tools, measured.

`./check.sh` builds, typechecks, lints, runs the tests (which drive the real
`pi` binary and its TUI) and loads the checkout as a package in a throwaway
Pi agent directory.

## Licence

MIT, see [LICENSE](LICENSE). The bundled SCI is EPL 1.0 ([SCI-LICENSE](SCI-LICENSE));
code adapted from Pi is MIT ([PI-LICENSE](PI-LICENSE)).
