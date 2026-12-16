#!/usr/bin/env bash
# Run on your Mac:  bash ~/gsoc/gemara-lab/run_repro.sh
set -u
cd "$(dirname "$0")"
LOG=logs/repro-$(date +%Y%m%d-%H%M%S).log
exec > >(tee "$LOG") 2>&1
FIX=$PWD/gemara/test/test-data/good-evaluation-log-unstarted.yaml
date; go version
echo "== input (gemara $(git -C gemara describe --tags --exact-match) fixture good-evaluation-log-unstarted.yaml)"
grep -nE 'entry-id: OSPS-AC-01\.0|result:|steps-executed' "$FIX" | grep -v '^1[0-9]:'
cd repro
[ -f go.mod ] || go mod init gemaralab/repro >/dev/null 2>&1
go mod edit -replace github.com/gemaraproj/go-gemara=../go-gemara
go get gopkg.in/yaml.v3 >/dev/null 2>&1
for ref in v0.13.0 main; do
  if [ $ref = main ]; then git -C ../go-gemara fetch -q origin HEAD && git -C ../go-gemara checkout -q FETCH_HEAD; else git -C ../go-gemara checkout -q $ref; fi
  go mod tidy >/dev/null 2>&1
  echo "== go-gemara $ref ($(git -C ../go-gemara rev-parse --short HEAD)): Load -> yaml.Marshal"
  grep -n 'StepsExecuted ' ../go-gemara/generated_types.go
  go run . "$FIX"
done
git -C ../go-gemara checkout -q v0.13.0
cd ..
. .venv/bin/activate
echo "== gemara-python $(git -C gemara-python rev-parse --short HEAD): load -> model_dump"
python3 repro/py_repro.py "$FIX"
echo "== log: $LOG"
