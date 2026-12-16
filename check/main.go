// Forward-compat check: load Gemara v1.6.0 artifacts with go-gemara (types from spec v1.5.0)
// and report (a) Load errors and (b) fields that are silently lost on decode.
package main

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"

	gemara "github.com/gemaraproj/go-gemara"
	"github.com/gemaraproj/go-gemara/fetcher"
	"gopkg.in/yaml.v3"
)

type loader func(ctx context.Context, path string) (any, error)

func load[T any](ctx context.Context, path string) (any, error) {
	return gemara.Load[T](ctx, &fetcher.File{}, path)
}

func paths(prefix string, v any, out map[string]bool) {
	switch t := v.(type) {
	case map[string]any:
		for k, val := range t {
			p := prefix + "." + k
			out[p] = true
			paths(p, val, out)
		}
	case []any:
		for i, val := range t {
			paths(fmt.Sprintf("%s[%d]", prefix, i), val, out)
		}
	}
}

func norm(v any) any { // yaml.v3 -> json-compatible
	b, _ := json.Marshal(v)
	var o any
	_ = json.Unmarshal(b, &o)
	return o
}

func main() {
	ctx := context.Background()
	fails, lossy, ok, skipped := 0, 0, 0, 0
	for _, f := range os.Args[1:] {
		raw, err := os.ReadFile(f)
		if err != nil {
			continue
		}
		var doc map[string]any
		if yaml.Unmarshal(raw, &doc) != nil || doc == nil {
			skipped++
			continue
		}
		md, _ := doc["metadata"].(map[string]any)
		typ, _ := md["type"].(string)
		l, found := registry[typ]
		if !found {
			fmt.Printf("NOTYPE  %s  metadata.type=%q has no go-gemara type\n", f, typ)
			skipped++
			continue
		}
		abs, _ := filepath.Abs(f)
		got, err := l(ctx, abs)
		if err != nil {
			fails++
			fmt.Printf("FAIL    %s  (%s)  %v\n", f, typ, err)
			continue
		}
		before, after := map[string]bool{}, map[string]bool{}
		paths("", norm(doc), before)
		paths("", norm(got), after)
		var lost []string
		for p := range before {
			if !after[p] {
				lost = append(lost, p)
			}
		}
		sort.Strings(lost)
		if len(lost) > 0 {
			lossy++
			fmt.Printf("LOSSY   %s  (%s)  %d field(s) dropped: %s\n", f, typ, len(lost), strings.Join(lost, ", "))
		} else {
			ok++
			fmt.Printf("OK      %s  (%s)\n", f, typ)
		}
	}
	fmt.Printf("\nSUMMARY ok=%d lossy=%d fail=%d skipped=%d\n", ok, lossy, fails, skipped)
}
