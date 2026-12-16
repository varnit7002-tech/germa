# gemara-lab

I'm applying to the OpenSSF mentorship **Dogfooding Gemara's Onboarding** (Winter 2027). Before writing my cover letter, I wanted to see how Gemara holds up against itself: does what the spec says match what the SDKs and the docs actually do?

So I ran four checks against **Gemara v1.6.0**. Every script here runs on a clean Mac and writes its full output to `logs/`.

| # | Check | Script | Result |
|---|---|---|---|
| 1 | go-gemara v0.13.0 (types from spec v1.5.0) loads every v1.6.0 fixture and example without losing fields | `run.sh` | Forward compatibility holds: 42 OK. One expected bad fixture fails, and two files lose `steps-executed: 0` (see 4) |
| 2 | Every full YAML document in the website tutorials validates against v1.6.0 | `run_docs.sh` | 12 of 14 valid; the 2 failures are partial step-by-step snippets |
| 3 | The 7 downloadable examples on the website, plus the references between them | `run_examples.sh` | All valid, 19/19 references resolve. Only `policy-example.yaml` is checked in website CI (covered by website#59) |
| 4 | Differential test: cue vs gemara-python on 52 files, then a Go vs Python round trip | `run_python.sh`, `run_repro.sh` | **Found a bug:** go-gemara drops an explicit `steps-executed: 0`, so a *Not Run* assessment can't be told apart from an *Unknown* one. gemara-python keeps it. |

Write-up for check 4: [`ISSUE-steps-executed.md`](ISSUE-steps-executed.md)

## Run it
Needs Go, Python 3, git and `cue` (`brew install cue`).

```
bash run.sh            # SDK vs spec fixtures
bash run_docs.sh       # tutorial snippets
bash run_examples.sh   # downloadable examples + references
bash run_python.sh     # cue vs gemara-python
bash run_repro.sh      # steps-executed round trip, Go vs Python
```

The scripts clone the Gemara repos next to themselves; those clones are git-ignored.

## What I didn't check
- Only v1.6.0 fixtures and the website as of 17 Dec 2026.
- gemara-python accepts 13 fixtures that cue rejects. All 13 break cross-field rules, which its README lists as a known limitation, so I didn't count them as bugs.
- I haven't looked at gemara-mcp or @gemara/react yet.
