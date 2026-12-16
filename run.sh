#!/usr/bin/env bash
# Run on your Mac:  bash ~/gsoc/gemara-lab/run.sh
set -u
cd "$(dirname "$0")"
LOG=logs/run-$(date +%Y%m%d-%H%M%S).log
exec > >(tee "$LOG") 2>&1
echo "== env"; date; go version; uname -sm
SPEC=v1.6.0; SDK=v0.13.0
[ -d gemara/.git ] || { rmdir gemara 2>/dev/null; git clone -q https://github.com/gemaraproj/gemara.git; }
[ -d go-gemara/.git ] || { rmdir go-gemara 2>/dev/null; git clone -q https://github.com/gemaraproj/go-gemara.git; }
git -C gemara fetch -q --tags; git -C gemara checkout -q $SPEC
git -C go-gemara fetch -q --tags; git -C go-gemara checkout -q $SDK
echo "== spec $(git -C gemara rev-parse --short HEAD) ($SPEC) | sdk $(git -C go-gemara rev-parse --short HEAD) ($SDK)"
grep -n '^SPECVERSION' go-gemara/Makefile
# registry of every exported struct type in the SDK whose name is a metadata.type value
{
  printf 'package main\n\nimport (\n\t"context"\n\n\tgemara "github.com/gemaraproj/go-gemara"\n)\n\nvar registry = map[string]loader{\n'
  grep -oE '^type [A-Z][A-Za-z]+ struct' go-gemara/generated_types.go \
   | awk '{print $2}' | sort -u | while read T; do
     echo "  \"$T\": func(c context.Context, p string) (any, error) { return load[gemara.$T](c, p) },"
   done
  echo '}'
} > check/registry_gen.go
cd check
[ -f go.mod ] || go mod init gemaralab/check >/dev/null 2>&1
go mod edit -replace github.com/gemaraproj/go-gemara=../go-gemara
go get gopkg.in/yaml.v3 >/dev/null 2>&1; go mod tidy >/dev/null 2>&1
go build -o ../bin-check . || { echo "BUILD FAILED"; exit 1; }
cd ..
echo "== artifacts: every YAML in gemara $SPEC test/ + examples/ (valid AND negative fixtures; see paths)"
FILES=$(find gemara/test gemara/examples -name '*.y*ml' 2>/dev/null | sort)
if command -v cue >/dev/null; then
  echo "== cue vet against $SPEC (which fixtures are actually valid)"
  for f in $FILES; do t=$(awk '/^  type:/{print $2; exit}' "$f" | tr -d '"'); [ -n "$t" ] || continue
    (cd gemara && cue vet -c -d "#$t" . "../$f" >/dev/null 2>&1) && echo "VALID   $f" || echo "INVALID $f"; done
else echo "(cue not installed: brew install cue-lang/tap/cue  to also mark which fixtures are valid)"; fi
echo "== go-gemara $SDK Load"
./bin-check $FILES
echo "== log: $LOG"
