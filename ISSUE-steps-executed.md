Repo: gemaraproj/go-gemara

Title: EvaluationLog round trip drops `steps-executed: 0`, so a Not Run assessment looks like an Unknown one

### Describe the bug
`AssessmentLog.StepsExecuted` is generated as a plain `int64` with `omitempty`:

    StepsExecuted int64 `json:"steps-executed,omitempty" yaml:"steps-executed,omitempty"`

When a log is loaded and written back, an explicit `steps-executed: 0` is removed. The spec's own fixture uses the two forms for different things: in `test/test-data/good-evaluation-log-unstarted.yaml`, the **Not Run** assessment records `steps-executed: 0` (it never began), and the **Unknown** assessment leaves the field out ("no timing is asserted"). After a round trip through go-gemara both look the same.

gemara-python keeps the `0`, so the two official SDKs write different output for the same valid v1.6.0 document.

### To Reproduce
gemara v1.6.0, go-gemara v0.13.0 and main (3ef3eef), gemara-python 01b805f, Go 1.27.5, macOS arm64.

1. Load `good-evaluation-log-unstarted.yaml` with `gemara.Load[gemara.EvaluationLog]`.
2. Write it back with `yaml.Marshal` and read `steps-executed` for each assessment.

| Assessment | Result | Input | go-gemara | gemara-python |
|---|---|---|---|---|
| OSPS-AC-01.01 | Not Run | `0` | absent | `0` |
| OSPS-AC-01.02 | Unknown | absent | absent | absent |
| OSPS-AC-01.04 | Passed | `1` | `1` | `1` |

Script and full log: https://github.com/varnit7002-tech/gemara-lab

### Expected behavior
An explicit `steps-executed: 0` is kept, as gemara-python does, so Not Run and Unknown stay distinct.

### Possible fix (for maintainers to decide)
The spec already uses `@go(...,optional=nillable)` for `plan` on the same struct. Using it for `steps-executed` would make the field `*int64`, so 0 and absent are different values. That changes the Go API (`StepsExecuted` is incremented in `assessment_log.go`), so I'd like your view before opening a PR.
